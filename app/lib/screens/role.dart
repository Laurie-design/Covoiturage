import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../widgets.dart';
import 'accueil.dart';

const _passager =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#FFCE00" stroke-width="1.8" stroke-linecap="round"><circle cx="12" cy="7" r="4"/><path d="M4 21c1.5-4.5 4.5-7 8-7s6.5 2.5 8 7"/></svg>';

const _conducteur =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#0B1A12" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M5 17h14M3 13l2-6a2 2 0 0 1 2-1.4h10A2 2 0 0 1 19 7l2 6v4H3z"/><circle cx="7.5" cy="17" r="2"/><circle cx="16.5" cy="17" r="2"/></svg>';

/// Choix du profil, juste après l'inscription.
class Role extends StatelessWidget {
  const Role(this.utilisateur, {super.key});

  final Map<String, dynamic> utilisateur;

  @override
  Widget build(BuildContext context) {
    // Les deux écrans de destination ne sont pas encore construits.
    void choisir() => remplacerTout(context, Accueil(utilisateur));

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 48, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Vous êtes ?', style: titre(40)),
              const SizedBox(height: 24),
              Expanded(
                child: _Carte(
                  texte: 'Passager',
                  icone: _passager,
                  fond: Couleurs.vert,
                  encre: Colors.white,
                  rond: Couleurs.nuit.withValues(alpha: .25),
                  tailleRond: 170,
                  onTap: choisir,
                ),
              ),
              const SizedBox(height: 24),
              Expanded(
                child: _Carte(
                  texte: 'Conducteur',
                  icone: _conducteur,
                  fond: Couleurs.jaune,
                  encre: Couleurs.nuit,
                  rond: Couleurs.rouge,
                  tailleRond: 150,
                  onTap: choisir,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Carte extends StatelessWidget {
  const _Carte({
    required this.texte,
    required this.icone,
    required this.fond,
    required this.encre,
    required this.rond,
    required this.tailleRond,
    required this.onTap,
  });

  final String texte;
  final String icone;
  final Color fond;
  final Color encre;
  final Color rond;
  final double tailleRond;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: fond,
    borderRadius: BorderRadius.circular(28),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Stack(
        children: [
          Positioned(
            right: -36,
            bottom: -36,
            child: Container(
              width: tailleRond,
              height: tailleRond,
              decoration: BoxDecoration(color: rond, shape: BoxShape.circle),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                SvgPicture.string(icone, width: 56, height: 56),
                Text(texte, style: titre(32, couleur: encre)),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
