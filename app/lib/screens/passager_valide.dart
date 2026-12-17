import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../widgets.dart';

/// Grand écran vert après un code accepté : lisible d'un coup d'œil.
class PassagerValide extends StatelessWidget {
  const PassagerValide(this.p, {super.key, required this.onSuite});

  final Map<String, dynamic> p;
  final VoidCallback onSuite;

  @override
  Widget build(BuildContext context) {
    final places = p['seats'] as int;
    final valides = p['checked_count'] as int;
    final total = p['passengers_count'] as int;
    // Un code déjà passé doit se voir : quelqu'un d'autre l'a peut-être montré.
    final deja = p['already_checked'] == true;

    return Material(
      color: deja ? Couleurs.nuit : Couleurs.vert,
      child: Stack(
        children: [
          const Positioned(
            left: -90,
            top: -90,
            child: _Rond(240, Couleurs.jaune),
          ),
          const Positioned(
            right: 36,
            top: 70,
            child: _Rond(22, Couleurs.rouge),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 56, 16, 24),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 48,
                    backgroundColor: Colors.white,
                    child: Icon(
                      deja ? Icons.priority_high : Icons.check,
                      size: 56,
                      color: deja ? Couleurs.rouge : Couleurs.vert,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    deja ? 'Déjà validé' : 'Validé !',
                    style: titre(36, couleur: Colors.white),
                  ),
                  const SizedBox(height: 32),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 36,
                          backgroundColor: Couleurs.vert,
                          child: Text(
                            p['initials'] as String,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          p['name'] as String,
                          textAlign: TextAlign.center,
                          style: titre(30),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Couleurs.jaune,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            places > 1 ? '$places places' : '1 place',
                            style: titre(18),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          '${p['from_city']} → ${p['to_city']}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '$valides / $total',
                    style: titre(28, couleur: Colors.white),
                  ),
                  const SizedBox(height: 16),
                  Bouton(
                    valides >= total ? 'Terminer' : 'Suivant',
                    onPressed: onSuite,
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
