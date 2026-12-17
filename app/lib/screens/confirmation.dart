import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../theme.dart';
import '../widgets.dart';
import 'mes_trajets.dart';

/// Réservation payée : code à montrer au conducteur.
class Confirmation extends StatelessWidget {
  const Confirmation(this.reservation, {super.key});

  final Map<String, dynamic> reservation;

  /// +22891112233 devient « 91 11 22 33 ».
  String _numero(String telephone) => telephone
      .replaceFirst('+228', '')
      .replaceAllMapped(RegExp(r'.{2}'), (m) => '${m[0]} ')
      .trim();

  @override
  Widget build(BuildContext context) {
    final telephone = reservation['driver_phone'] as String?;

    return Scaffold(
      backgroundColor: Couleurs.vert,
      body: Stack(
        children: [
          Positioned(left: -90, top: -90, child: _Rond(240, Couleurs.jaune)),
          const Positioned(
            right: 36,
            top: 70,
            child: _Rond(22, Couleurs.rouge),
          ),
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 64),
                Container(
                  width: 80,
                  height: 80,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check,
                    size: 44,
                    color: Couleurs.vert,
                  ),
                ),
                const SizedBox(height: 16),
                Text('Confirmé !', style: titre(36, couleur: Colors.white)),
                const SizedBox(height: 40),
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 26,
                          horizontal: 22,
                        ),
                        child: SelectableText(
                          reservation['code'] as String,
                          style: titre(44).copyWith(letterSpacing: 3),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 22),
                        child: QrImageView(
                          data: reservation['code'] as String,
                          size: 150,
                          padding: EdgeInsets.zero,
                          semanticsLabel: 'QR code de la réservation',
                        ),
                      ),
                      const Divider(
                        height: 2,
                        thickness: 2,
                        color: Color(0xFFE2ECE6),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(22),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                children: [
                                  _etape(
                                    reservation['departure'] as String,
                                    reservation['from_city'] as String,
                                    Couleurs.vert,
                                  ),
                                  const SizedBox(height: 8),
                                  _etape(
                                    reservation['arrival'] as String,
                                    reservation['to_city'] as String,
                                    Couleurs.rouge,
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Couleurs.jaune,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                prix(reservation['amount'] as int),
                                style: titre(20),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (telephone != null) ...[
                        const Divider(height: 1, color: Color(0xFFE2ECE6)),
                        Padding(
                          padding: const EdgeInsets.all(18),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.phone_outlined,
                                color: Couleurs.vert,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  reservation['driver'] as String,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              SelectableText(
                                _numero(telephone),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
                  child: Row(
                    children: [
                      Expanded(
                        child: Bouton(
                          'Mes trajets',
                          onPressed: () {
                            final nav = Navigator.of(context)
                              ..popUntil((r) => r.isFirst);
                            nav.push(
                              MaterialPageRoute<void>(
                                builder: (_) => const MesTrajets(),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      IconButton(
                        tooltip: 'Partager',
                        onPressed: () => alerte(context, 'Bientôt disponible'),
                        icon: const Icon(Icons.ios_share, color: Colors.white),
                        style: IconButton.styleFrom(
                          backgroundColor: Couleurs.nuit,
                          fixedSize: const Size(58, 58),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _etape(String heure, String ville, Color point) => Row(
    children: [
      SizedBox(
        width: 54,
        child: Text(
          heure,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(color: point, shape: BoxShape.circle),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          ville,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
    ],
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
