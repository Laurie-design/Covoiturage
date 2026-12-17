import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../widgets.dart';
import 'mes_trajets.dart';
import 'profil.dart';
import 'resultats.dart';
import 'verifications.dart';

/// Accueil passager : recherche d'un trajet.
class Accueil extends StatefulWidget {
  const Accueil(this.utilisateur, {super.key});

  final Map<String, dynamic> utilisateur;

  @override
  State<Accueil> createState() => _AccueilState();
}

class _AccueilState extends State<Accueil> {
  final _depart = TextEditingController(text: 'Lomé');
  final _arrivee = TextEditingController();
  int _ecart = 0; // jours après aujourd'hui
  int _places = 1;

  @override
  void dispose() {
    _depart.dispose();
    _arrivee.dispose();
    super.dispose();
  }

  DateTime _date(int ecart) {
    final t = DateTime.now();
    return DateTime(t.year, t.month, t.day + ecart);
  }

  Future<int?> _choisir(int nombre, String Function(int) libelle) =>
      showModalBottomSheet<int>(
        context: context,
        backgroundColor: Colors.white,
        builder: (context) => SafeArea(
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: nombre,
            itemBuilder: (context, i) => ListTile(
              title: Text(
                libelle(i),
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              onTap: () => Navigator.pop(context, i),
            ),
          ),
        ),
      );

  Future<void> _choisirDate() async {
    final i = await _choisir(14, (i) => libelleDate(_date(i)));
    if (i != null) setState(() => _ecart = i);
  }

  Future<void> _choisirPlaces() async {
    final i = await _choisir(4, (i) => '${i + 1}');
    if (i != null) setState(() => _places = i + 1);
  }

  void _bientot() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Bientôt disponible')));
  }

  void _rechercher() {
    final depart = _depart.text.trim();
    final arrivee = _arrivee.text.trim();
    if (depart.isEmpty || arrivee.isEmpty) {
      alerte(context, 'Départ et arrivée ?');
      return;
    }
    FocusScope.of(context).unfocus();
    ouvrir(
      context,
      Resultats(
        depart: depart,
        arrivee: arrivee,
        date: _date(_ecart),
        places: _places,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    bottomNavigationBar: MenuBas(
      actif: 0,
      onTap: (i) => ouvrirOnglet(context, actif: 0, cible: i),
    ),
    body: SingleChildScrollView(
      child: Stack(
        children: [
          _Entete(onNotifications: _bientot),
          Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              MediaQuery.paddingOf(context).top + 140,
              16,
              24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _carteRecherche(),
                const SizedBox(height: 28),
                Text('Populaires', style: titre(20)),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _destination('Kpalimé', '2 500 F', Couleurs.vert),
                    const SizedBox(width: 10),
                    _destination(
                      'Atakpamé',
                      '3 500 F',
                      Couleurs.jaune,
                      encre: Couleurs.nuit,
                    ),
                    const SizedBox(width: 10),
                    _destination('Kara', '8 000 F', Couleurs.rouge),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _carteRecherche() => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(
          color: Couleurs.nuit.withValues(alpha: .14),
          blurRadius: 32,
          offset: const Offset(0, 12),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Lieu('Départ', _depart, Couleurs.vert),
        const SizedBox(height: 10),
        _Lieu('Arrivée', _arrivee, Couleurs.rouge),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _Option(
                Icons.calendar_today_outlined,
                libelleDate(_date(_ecart)),
                _choisirDate,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _Option(Icons.person_outline, '$_places', _choisirPlaces),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Bouton('Rechercher', onPressed: _rechercher),
      ],
    ),
  );

  Widget _destination(
    String ville,
    String prix,
    Color fond, {
    Color encre = Colors.white,
  }) => Expanded(
    child: Material(
      color: fond,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _arrivee.text = ville,
        child: Container(
          height: 108,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              FittedBox(
                child: Text(
                  ville,
                  style: TextStyle(
                    color: encre,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                prix,
                style: TextStyle(
                  color: encre,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Entete extends StatelessWidget {
  const _Entete({required this.onNotifications});

  final VoidCallback onNotifications;

  @override
  Widget build(BuildContext context) {
    final haut = MediaQuery.paddingOf(context).top;

    return Container(
      height: haut + 212,
      color: Couleurs.vert,
      child: Stack(
        children: [
          const Positioned(
            right: -70,
            top: -50,
            child: _Rond(220, Couleurs.jaune),
          ),
          const Positioned(
            right: 120,
            top: 40,
            child: _Rond(28, Couleurs.rouge),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, haut + 12, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('TransPorto', style: titre(22, couleur: Colors.white)),
                    IconButton(
                      tooltip: 'Notifications',
                      onPressed: onNotifications,
                      icon: const Icon(
                        Icons.notifications_none,
                        color: Colors.white,
                      ),
                      style: IconButton.styleFrom(
                        backgroundColor: Couleurs.nuit,
                        fixedSize: const Size(44, 44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  'Où allez-vous ?',
                  style: titre(40, couleur: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Rond extends StatelessWidget {
  const _Rond(this.taille, this.couleur);

  final double taille;
  final Color couleur;

  @override
  Widget build(BuildContext context) => Container(
    width: taille,
    height: taille,
    decoration: BoxDecoration(color: couleur, shape: BoxShape.circle),
  );
}

class _Lieu extends StatelessWidget {
  const _Lieu(this.indice, this.controller, this.point);

  final String indice;
  final TextEditingController controller;
  final Color point;

  @override
  Widget build(BuildContext context) => Container(
    height: 56,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: BoxDecoration(
      color: Couleurs.menthe,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: point, shape: BoxShape.circle),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: TextField(
            controller: controller,
            textCapitalization: TextCapitalization.words,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 17),
            decoration: InputDecoration(
              hintText: indice,
              hintStyle: const TextStyle(color: Couleurs.gris),
              border: InputBorder.none,
            ),
          ),
        ),
      ],
    ),
  );
}

class _Option extends StatelessWidget {
  const _Option(this.icone, this.texte, this.onTap);

  final IconData icone;
  final String texte;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: onTap,
    icon: Icon(icone, size: 18, color: Couleurs.vert),
    label: Text(texte),
    style: TextButton.styleFrom(
      backgroundColor: Couleurs.menthe,
      foregroundColor: Couleurs.nuit,
      minimumSize: const Size.fromHeight(48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
    ),
  );
}

/// Passe d'un onglet du menu à l'autre. L'accueil reste au fond de la pile.
void ouvrirOnglet(
  BuildContext context, {
  required int actif,
  required int cible,
}) {
  if (cible == actif) return;
  if (cible == 0) {
    Navigator.popUntil(context, (r) => r.isFirst);
    return;
  }
  final page = switch (cible) {
    1 => const MesTrajets(),
    2 => const Verifications(),
    3 => const Profil(),
    _ => null,
  };
  if (page == null) {
    alerte(context, 'Bientôt disponible');
  } else if (actif == 0 || cible == 2) {
    ouvrir(context, page);
  } else {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(builder: (_) => page),
    );
  }
}

/// Menu du bas ; `actif` est l'onglet affiché.
class MenuBas extends StatelessWidget {
  const MenuBas({super.key, required this.actif, required this.onTap});

  final int actif;
  final ValueChanged<int> onTap;

  static const _entrees = [
    (Icons.search, 'Chercher'),
    (Icons.calendar_today_outlined, 'Trajets'),
    (Icons.add_circle_outline, 'Publier'),
    (Icons.person_outline, 'Profil'),
  ];

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: Color(0xFFE2ECE6))),
    ),
    child: SafeArea(
      child: Row(
        children: [
          for (final (i, (icone, texte)) in _entrees.indexed)
            Expanded(
              child: InkWell(
                onTap: () => onTap(i),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        icone,
                        size: 22,
                        color: i == actif ? Couleurs.vert : Couleurs.gris,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        texte,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: i == actif
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: i == actif ? Couleurs.vert : Couleurs.gris,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
