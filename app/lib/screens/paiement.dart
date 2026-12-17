import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets.dart';
import 'confirmation.dart';

/// Choix du moyen de paiement et paiement de la réservation.
class Paiement extends StatefulWidget {
  const Paiement({super.key, required this.trajet, required this.places});

  final Map<String, dynamic> trajet;
  final int places;

  @override
  State<Paiement> createState() => _PaiementState();
}

class _PaiementState extends State<Paiement> with Envoi {
  final _telephone = TextEditingController();
  String _moyen = 'mixx';

  /// Identifie cette tentative : un double appui ne paie pas deux fois.
  final _cle = List.generate(
    32,
    (_) => Random.secure().nextInt(16).toRadixString(16),
  ).join();

  @override
  void initState() {
    super.initState();
    _preremplir();
  }

  Future<void> _preremplir() async {
    final moi = await Api.moi();
    final numero = (moi?['phone'] as String?)?.replaceFirst('+228', '');
    if (mounted && numero != null && _telephone.text.isEmpty) {
      _telephone.text = numero;
    }
  }

  @override
  void dispose() {
    _telephone.dispose();
    super.dispose();
  }

  int get _total => (widget.trajet['price'] as int) * widget.places;

  void _payer() => envoyer(() async {
    final reservation = await Api.reserver(
      trajet: widget.trajet['id'] as int,
      moyen: _moyen,
      telephone: _telephone.text,
      places: widget.places,
      cle: _cle,
    );
    if (!mounted) return;
    // On garde l'accueil, on retire le détail et le paiement.
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute<void>(builder: (_) => Confirmation(reservation)),
      (route) => route.isFirst,
    );
  });

  @override
  Widget build(BuildContext context) {
    final trajet = widget.trajet;
    final date = DateTime.parse(trajet['date'] as String);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: BoutonRetour(),
              ),
              const SizedBox(height: 24),
              Text('Paiement', style: titre(34)),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Couleurs.menthe,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${trajet['from_city']} → ${trajet['to_city']}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${libelleDate(date)} · ${trajet['departure']}'
                            '${widget.places > 1 ? ' · ${widget.places} places' : ''}',
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF4D5E55),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(prix(_total), style: titre(22)),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(child: _moyenCarte('mixx', 'Mixx by Yas')),
                  const SizedBox(width: 12),
                  Expanded(child: _moyenCarte('moov', 'Moov Money')),
                ],
              ),
              const SizedBox(height: 24),
              Champ(
                'Numéro Mobile Money',
                controller: _telephone,
                telephone: true,
              ),
              const SizedBox(height: 48),
              Bouton(
                'Payer ${prix(_total)}',
                onPressed: _payer,
                charge: charge,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _moyenCarte(String cle, String nom) {
    final choisi = _moyen == cle;

    return Semantics(
      selected: choisi,
      button: true,
      child: GestureDetector(
        onTap: () => setState(() => _moyen = cle),
        child: Container(
          height: 120,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: choisi ? Couleurs.jaune : Couleurs.menthe,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: choisi ? Couleurs.nuit : Colors.transparent,
              width: 3,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(
                choisi ? Icons.radio_button_checked : Icons.radio_button_off,
                color: Couleurs.nuit,
              ),
              Text(
                nom,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
