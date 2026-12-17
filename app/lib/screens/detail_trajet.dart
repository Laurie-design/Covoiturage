import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets.dart';
import 'paiement.dart';
import 'piece_identite.dart';

/// Détail d'un trajet, avec le bouton de réservation.
class DetailTrajet extends StatefulWidget {
  const DetailTrajet(this.id, this.places, {super.key});

  final int id;
  final int places;

  @override
  State<DetailTrajet> createState() => _DetailTrajetState();
}

class _DetailTrajetState extends State<DetailTrajet> {
  late Future<Map<String, dynamic>> _reponse = Api.trajet(widget.id);

  Future<void> _reserver(Map<String, dynamic> trajet, bool peutReserver) async {
    if (peutReserver) {
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => Paiement(trajet: trajet, places: widget.places),
        ),
      );
      if (mounted) setState(() => _reponse = Api.trajet(widget.id));
      return;
    }
    try {
      final statut = (await Api.verifications())['identity'];
      if (!mounted) return;
      if (statut == 'pending') {
        alerte(context, 'Identité en cours de vérification');
        return;
      }
      if (statut != 'approved') {
        final envoye = await Navigator.push<bool>(
          context,
          MaterialPageRoute(builder: (_) => const PieceIdentite()),
        );
        if (envoye != true || !mounted) return;
        alerte(context, 'Envoyé. Validation en attente.');
      }
      setState(() => _reponse = Api.trajet(widget.id));
    } on ApiException catch (e) {
      if (mounted) alerte(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _reponse,
    builder: (context, s) {
      if (s.connectionState != ConnectionState.done || s.hasError) {
        final erreur = s.error;
        return Scaffold(
          backgroundColor: Couleurs.menthe,
          body: SafeArea(
            child: Stack(
              children: [
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: BoutonRetour(),
                ),
                Center(
                  child: erreur == null
                      ? const CircularProgressIndicator()
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              erreur is ApiException
                                  ? erreur.message
                                  : 'Erreur',
                              style: titre(22),
                            ),
                            Lien(
                              'Réessayer',
                              onPressed: () => setState(
                                () => _reponse = Api.trajet(widget.id),
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        );
      }

      final trajet = s.data!['trip'] as Map<String, dynamic>;
      return Scaffold(
        backgroundColor: Couleurs.menthe,
        bottomNavigationBar: _barre(trajet, s.data!['can_book'] as bool),
        body: ListView(
          padding: EdgeInsets.zero,
          children: [
            _entete(trajet),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _conducteur(trajet),
                  const SizedBox(height: 12),
                  _atouts(trajet),
                  const SizedBox(height: 12),
                  _places(trajet),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _entete(Map<String, dynamic> trajet) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: const BoxDecoration(
      color: Couleurs.vert,
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
    ),
    child: Stack(
      children: [
        Positioned(
          right: -60,
          top: -70,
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
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  tooltip: 'Retour',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.chevron_left, color: Colors.white),
                  style: IconButton.styleFrom(
                    backgroundColor: Couleurs.nuit,
                    fixedSize: const Size(44, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                _etape(
                  trajet['departure'] as String,
                  trajet['from_city'] as String,
                  trajet['from'] as String,
                  Colors.white,
                ),
                const SizedBox(height: 14),
                _etape(
                  trajet['arrival'] as String,
                  trajet['to_city'] as String,
                  trajet['to'] as String,
                  Couleurs.rouge,
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _etape(String heure, String ville, String lieu, Color point) => Row(
    children: [
      SizedBox(
        width: 70,
        child: Text(heure, style: titre(22, couleur: Colors.white)),
      ),
      Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(
          color: point,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(ville, style: titre(26, couleur: Colors.white)),
            // Le quartier n'est affiché que s'il précise la ville.
            if (lieu != ville)
              Text(
                lieu,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
      ),
    ],
  );

  BoxDecoration _blanc(double rayon) => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(rayon),
  );

  Widget _conducteur(Map<String, dynamic> trajet) => Container(
    padding: const EdgeInsets.all(16),
    decoration: _blanc(22),
    child: Row(
      children: [
        CircleAvatar(
          radius: 28,
          backgroundColor: Couleurs.vert,
          foregroundColor: Colors.white,
          child: Text(
            trajet['initials'] as String,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            trajet['driver'] as String,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
        ),
        if (trajet['driver_verified'] as bool)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: const ShapeDecoration(
              color: Couleurs.vert,
              shape: StadiumBorder(),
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
    ),
  );

  /// Véhicule, climatisation, bagage : seulement ce que le trajet propose.
  Widget _atouts(Map<String, dynamic> trajet) {
    final atouts = [
      if (trajet['car'] != null)
        (Icons.directions_car_outlined, trajet['car'] as String),
      if (trajet['air_conditioned'] as bool) (Icons.ac_unit, 'Clim'),
      if (trajet['luggage'] as bool) (Icons.luggage_outlined, 'Bagage'),
    ];

    return Row(
      children: [
        for (final (i, (icone, texte)) in atouts.indexed) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: Container(
              height: 92,
              decoration: _blanc(20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icone, size: 26, color: Couleurs.vert),
                  const SizedBox(height: 8),
                  Text(
                    texte,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _places(Map<String, dynamic> trajet) {
    final libres = trajet['seats_left'] as int;
    final total = trajet['seats_total'] as int;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _blanc(22),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Places libres',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
          Semantics(
            label: '$libres places libres sur $total',
            child: Row(
              children: [
                for (var i = 0; i < total; i++)
                  Container(
                    width: 26,
                    height: 26,
                    margin: const EdgeInsets.only(left: 6),
                    decoration: BoxDecoration(
                      color: i < libres
                          ? Couleurs.vert
                          : const Color(0xFFE2ECE6),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _barre(Map<String, dynamic> trajet, bool peutReserver) => Container(
    decoration: const BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    child: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Text(prix(trajet['price'] as int), style: titre(26)),
            const SizedBox(width: 16),
            Expanded(
              child: Bouton(
                'Réserver',
                // Le paiement reste à construire.
                onPressed: () => _reserver(trajet, peutReserver),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
