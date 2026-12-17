import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets.dart';
import 'accueil.dart';
import 'bienvenue.dart';
import 'conducteur_trajets.dart';
import 'verifications.dart';

/// Profil du passager : identité, chiffres et réglages.
class Profil extends StatefulWidget {
  const Profil({super.key});

  @override
  State<Profil> createState() => _ProfilState();
}

class _ProfilState extends State<Profil> {
  late Future<Map<String, dynamic>> _profil = Api.profil();

  Future<void> _deconnecter() async {
    await Api.deconnecter();
    if (mounted) remplacerTout(context, const Bienvenue());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Couleurs.menthe,
    bottomNavigationBar: MenuBas(
      actif: 3,
      onTap: (i) => ouvrirOnglet(context, actif: 3, cible: i),
    ),
    body: FutureBuilder(
      future: _profil,
      builder: (context, s) {
        if (s.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (s.hasError) {
          final erreur = s.error;
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  erreur is ApiException ? erreur.message : 'Erreur',
                  style: titre(22),
                ),
                Lien(
                  'Réessayer',
                  onPressed: () => setState(() => _profil = Api.profil()),
                ),
                Lien('Déconnexion', onPressed: _deconnecter),
              ],
            ),
          );
        }
        final p = s.data!;

        return SingleChildScrollView(
          child: Column(
            children: [
              _Entete(p),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(child: _Chiffre('${p['trips']}', 'trajets')),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _Chiffre(
                        p['rating'] == null
                            ? '★ –'
                            : '★ ${p['rating'].toString().replaceFirst('.', ',')}',
                        'note',
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  children: [
                    for (final (icone, texte) in const [
                      (Icons.person_outline, 'Mes infos'),
                      (Icons.smartphone, 'Mobile Money'),
                    ])
                      _Ligne(
                        icone,
                        texte,
                        onTap: () => alerte(context, 'Bientôt disponible'),
                      ),
                    if (p['driver'] == true)
                      _Ligne(
                        Icons.route_outlined,
                        'Mes trajets conducteur',
                        onTap: () => ouvrir(context, const ConducteurTrajets()),
                      )
                    else
                      _Ligne(
                        Icons.directions_car_outlined,
                        'Devenir conducteur',
                        onTap: () => ouvrir(context, const Verifications()),
                      ),
                    _Ligne(
                      Icons.help_outline,
                      'Aide',
                      onTap: () => alerte(context, 'Bientôt disponible'),
                    ),
                    _Ligne(
                      Icons.logout,
                      'Déconnexion',
                      danger: true,
                      onTap: _deconnecter,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    ),
  );
}

class _Entete extends StatelessWidget {
  const _Entete(this.p);

  final Map<String, dynamic> p;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    clipBehavior: Clip.antiAlias,
    decoration: const BoxDecoration(
      color: Couleurs.vert,
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
    ),
    child: Stack(
      alignment: Alignment.topCenter,
      children: [
        Positioned(left: -70, bottom: -90, child: _Rond(200, Couleurs.jaune)),
        const Positioned(right: 40, top: 56, child: _Rond(22, Couleurs.rouge)),
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 36, 20, 28),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 44,
                  backgroundColor: Colors.white,
                  child: Text(
                    p['initials'] as String,
                    style: const TextStyle(
                      color: Couleurs.vert,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  p['name'] as String,
                  style: titre(28, couleur: Colors.white),
                ),
                if (p['verified'] == true) ...[
                  const SizedBox(height: 12),
                  Container(
                    height: 30,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Couleurs.nuit,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'Vérifié',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    ),
  );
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

class _Chiffre extends StatelessWidget {
  const _Chiffre(this.valeur, this.libelle);

  final String valeur;
  final String libelle;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(valeur, style: titre(28)),
        const SizedBox(height: 4),
        Text(
          libelle,
          style: const TextStyle(fontSize: 14, color: Color(0xFF4D5E55)),
        ),
      ],
    ),
  );
}

class _Ligne extends StatelessWidget {
  const _Ligne(
    this.icone,
    this.texte, {
    required this.onTap,
    this.danger = false,
  });

  final IconData icone;
  final String texte;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final couleur = danger ? const Color(0xFFB00D2B) : Couleurs.nuit;

    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 58),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: danger
            ? null
            : const BoxDecoration(
                border: Border(bottom: BorderSide(color: Color(0xFFE2ECE6))),
              ),
        child: Row(
          children: [
            Icon(icone, color: danger ? couleur : Couleurs.vert),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                texte,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: danger ? FontWeight.w700 : FontWeight.w600,
                  color: couleur,
                ),
              ),
            ),
            if (!danger) const Icon(Icons.chevron_right, color: Couleurs.gris),
          ],
        ),
      ),
    );
  }
}
