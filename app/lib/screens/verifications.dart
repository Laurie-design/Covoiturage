import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets.dart';
import 'conducteur_trajets.dart';
import 'permis.dart';
import 'piece_identite.dart';
import 'publier_trajet.dart';
import 'vehicule.dart';

/// Les trois documents à faire valider avant de publier un trajet.
class Verifications extends StatefulWidget {
  const Verifications({super.key});

  @override
  State<Verifications> createState() => _VerificationsState();
}

class _VerificationsState extends State<Verifications> {
  late Future<Map<String, dynamic>> _etat = Api.verifications();

  void _recharger() => setState(() => _etat = Api.verifications());

  Future<void> _publier() async {
    final publie = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const PublierTrajet()),
    );
    if (publie == true && mounted) {
      alerte(context, 'Trajet publié');
      ouvrir(context, const ConducteurTrajets());
    }
  }

  Future<void> _ouvrir(String type, String statut, Widget page) async {
    if (statut == 'pending') {
      alerte(context, 'Validation en attente');
      return;
    }
    if (statut == 'approved' && type != 'vehicle') return;
    final envoye = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
    if (envoye == true && mounted) {
      alerte(context, 'Envoyé. Validation en attente.');
      _recharger();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Couleurs.menthe,
    body: FutureBuilder(
      future: _etat,
      builder: (context, s) {
        final etat = s.data;
        final termine = s.connectionState == ConnectionState.done;
        const types = ['identity', 'license', 'vehicle'];
        final statuts = [
          for (final t in types) etat?[t] as String? ?? 'missing',
        ];
        final pret = statuts.every((x) => x == 'approved');

        return Column(
          children: [
            _Entete(statuts),
            Expanded(
              child: !termine
                  ? const Center(child: CircularProgressIndicator())
                  : s.hasError
                  ? Center(child: Lien('Réessayer', onPressed: _recharger))
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        _Ligne(
                          Icons.badge_outlined,
                          'Identité',
                          statuts[0],
                          () => _ouvrir(
                            'identity',
                            statuts[0],
                            const PieceIdentite(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _Ligne(
                          Icons.credit_card,
                          'Permis',
                          statuts[1],
                          () => _ouvrir('license', statuts[1], const Permis()),
                        ),
                        const SizedBox(height: 12),
                        _Ligne(
                          Icons.directions_car_outlined,
                          'Véhicule',
                          statuts[2],
                          () =>
                              _ouvrir('vehicle', statuts[2], const Vehicule()),
                        ),
                      ],
                    ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                child: Bouton(
                  'Publier un trajet',
                  onPressed: pret ? _publier : () {},
                  fond: pret ? Couleurs.jaune : const Color(0xFFD5E2DA),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _Entete extends StatelessWidget {
  const _Entete(this.statuts);

  final List<String> statuts;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    clipBehavior: Clip.antiAlias,
    decoration: const BoxDecoration(
      color: Couleurs.vert,
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
    ),
    child: Stack(
      children: [
        Positioned(
          right: -70,
          bottom: -90,
          child: Container(
            width: 200,
            height: 200,
            decoration: const BoxDecoration(
              color: Couleurs.jaune,
              shape: BoxShape.circle,
            ),
          ),
        ),
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  tooltip: 'Retour',
                  onPressed: () => Navigator.maybePop(context),
                  icon: const Icon(Icons.chevron_left, color: Colors.white),
                  style: IconButton.styleFrom(
                    backgroundColor: Couleurs.nuit,
                    fixedSize: const Size(44, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text('Vérifications', style: titre(32, couleur: Colors.white)),
                const SizedBox(height: 16),
                Row(
                  children: [
                    for (final s in statuts)
                      Container(
                        width: 40,
                        height: 8,
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          color: s == 'approved'
                              ? Couleurs.jaune
                              : Colors.white.withValues(alpha: .35),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _Ligne extends StatelessWidget {
  const _Ligne(this.icone, this.nom, this.statut, this.onTap);

  final IconData icone;
  final String nom;
  final String statut;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (texte, fond, encre) = switch (statut) {
      'approved' => ('Vérifié', Couleurs.vert, Colors.white),
      'pending' => ('En attente', Couleurs.jaune, Couleurs.nuit),
      'rejected' => ('Refusé', Couleurs.rouge, Colors.white),
      _ => ('', Colors.transparent, Couleurs.nuit),
    };

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: Couleurs.menthe,
                  shape: BoxShape.circle,
                ),
                child: Icon(icone, color: Couleurs.vert),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  nom,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (texte.isEmpty)
                const Icon(Icons.chevron_right, color: Couleurs.gris)
              else
                Container(
                  height: 30,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: fond,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    texte,
                    style: TextStyle(
                      color: encre,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
