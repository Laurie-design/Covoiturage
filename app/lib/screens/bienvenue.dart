import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme.dart';
import '../widgets.dart';
import 'connexion.dart';
import 'inscription.dart';

class Bienvenue extends StatelessWidget {
  const Bienvenue({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Couleurs.vert,
      body: Stack(
        children: [
          const Positioned(
            right: -140,
            top: 170,
            child: _Rond(380, Couleurs.jaune),
          ),
          const Positioned(
            left: 40,
            top: 300,
            child: _Rond(40, Couleurs.rouge),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 150,
            child: SvgPicture.asset(
              'assets/illustrations/route.svg',
              fit: BoxFit.fitWidth,
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: SvgPicture.asset(
                          'assets/illustrations/logo.svg',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'TransPorto',
                        style: titre(24, couleur: Colors.white),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    'Partagez\nla route.',
                    style: titre(52, couleur: Colors.white),
                  ),
                  const SizedBox(height: 32),
                  Bouton(
                    'Créer un compte',
                    onPressed: () => ouvrir(context, const Inscription()),
                  ),
                  const SizedBox(height: 12),
                  Bouton(
                    'Se connecter',
                    fond: Couleurs.nuit,
                    encre: Colors.white,
                    onPressed: () => ouvrir(context, const Connexion()),
                  ),
                ],
              ),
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
