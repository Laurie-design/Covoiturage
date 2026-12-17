import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../theme.dart';
import '../widgets.dart';

/// Reçu d'une réservation payée.
class Facture extends StatelessWidget {
  const Facture(this.r, {super.key, this.avecQr = true});

  final Map<String, dynamic> r;

  /// Le QR n'a de sens que pour un trajet à venir.
  final bool avecQr;

  String get _date {
    final d = DateTime.parse(r['date'] as String);
    String deux(int n) => n.toString().padLeft(2, '0');
    return '${deux(d.day)}/${deux(d.month)}/${d.year} · ${r['departure']}';
  }

  @override
  Widget build(BuildContext context) {
    final lignes = [
      ('Trajet', '${r['from_city']} → ${r['to_city']}'),
      ('Date', _date),
      ('Conducteur', r['driver'] as String),
      ('Places', '${r['seats']}'),
      ('Paiement', r['method'] == 'moov' ? 'Moov Money' : 'Mixx by Yas'),
    ];

    return Scaffold(
      backgroundColor: Couleurs.vert,
      body: Stack(
        children: [
          Positioned(
            right: -80,
            top: -80,
            child: Container(
              width: 220,
              height: 220,
              decoration: const BoxDecoration(
                color: Couleurs.jaune,
                shape: BoxShape.circle,
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 28),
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
                  const SizedBox(height: 20),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Reçu', style: titre(30)),
                              Container(
                                height: 30,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: Couleurs.nuit,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: SelectableText(
                                  r['code'] as String,
                                  style: const TextStyle(
                                    color: Couleurs.jaune,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
                          child: Column(
                            children: [
                              for (final (nom, valeur) in lignes)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 14),
                                  child: Row(
                                    children: [
                                      Text(
                                        nom,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          color: Color(0xFF4D5E55),
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Text(
                                          valeur,
                                          textAlign: TextAlign.right,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (avecQr)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 20),
                            child: QrImageView(
                              data: r['code'] as String,
                              size: 130,
                              padding: EdgeInsets.zero,
                              semanticsLabel: 'QR code de la réservation',
                            ),
                          ),
                        const Divider(
                          indent: 22,
                          endIndent: 22,
                          thickness: 2,
                          color: Color(0xFFE2ECE6),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(22, 20, 22, 24),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Total',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Container(
                                height: 48,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: Couleurs.jaune,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  prix(r['amount'] as int),
                                  style: titre(24),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Expanded(
                        child: Bouton(
                          'PDF',
                          onPressed: () =>
                              alerte(context, 'Bientôt disponible'),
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
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
