import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets.dart';
import 'detail_trajet.dart';

/// Trajets trouvés pour une recherche.
class Resultats extends StatefulWidget {
  const Resultats({
    super.key,
    required this.depart,
    required this.arrivee,
    required this.date,
    required this.places,
  });

  final String depart;
  final String arrivee;
  final DateTime date;
  final int places;

  @override
  State<Resultats> createState() => _ResultatsState();
}

class _ResultatsState extends State<Resultats> {
  String _tri = 'price';
  bool _clim = false;
  late Future<List<Map<String, dynamic>>> _trajets = _chercher();

  Future<List<Map<String, dynamic>>> _chercher() => Api.trajets(
    depart: widget.depart,
    arrivee: widget.arrivee,
    date: widget.date,
    places: widget.places,
    tri: _tri,
    clim: _clim,
  );

  void _relancer(VoidCallback changement) => setState(() {
    changement();
    _trajets = _chercher();
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Couleurs.menthe,
    body: Column(
      children: [
        _entete(),
        Expanded(
          child: FutureBuilder(
            future: _trajets,
            builder: (context, s) {
              if (s.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (s.hasError) {
                final erreur = s.error;
                return _Vide(
                  erreur is ApiException ? erreur.message : 'Erreur',
                  action: Lien('Réessayer', onPressed: () => _relancer(() {})),
                );
              }
              final trajets = s.data!;
              if (trajets.isEmpty) return const _Vide('Aucun trajet');
              return SafeArea(
                top: false,
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: trajets.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, i) =>
                      _CarteTrajet(trajets[i], widget.places),
                ),
              );
            },
          ),
        ),
      ],
    ),
  );

  Widget _entete() => Container(
    width: double.infinity,
    decoration: const BoxDecoration(
      color: Couleurs.vert,
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
    ),
    child: SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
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
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${widget.depart} → ${widget.arrivee}',
                    style: titre(24, couleur: Colors.white),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: [
                _Filtre(
                  'Prix',
                  _tri == 'price',
                  () => _relancer(() => _tri = 'price'),
                ),
                _Filtre(
                  'Heure',
                  _tri == 'time',
                  () => _relancer(() => _tri = 'time'),
                ),
                _Filtre('Clim', _clim, () => _relancer(() => _clim = !_clim)),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _Filtre extends StatelessWidget {
  const _Filtre(this.texte, this.actif, this.onTap);

  final String texte;
  final bool actif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onTap,
    style: TextButton.styleFrom(
      backgroundColor: actif ? Couleurs.jaune : Couleurs.nuit,
      foregroundColor: actif ? Couleurs.nuit : Colors.white,
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
    ),
    child: Text(texte),
  );
}

class _Vide extends StatelessWidget {
  const _Vide(this.message, {this.action});

  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SvgPicture.asset('assets/illustrations/voiture.svg', height: 140),
        const SizedBox(height: 16),
        Text(message, style: titre(22)),
        ?action,
      ],
    ),
  );
}

class _CarteTrajet extends StatelessWidget {
  const _CarteTrajet(this.trajet, this.places);

  final Map<String, dynamic> trajet;
  final int places;

  @override
  Widget build(BuildContext context) {
    final libres = trajet['seats_left'] as int;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => ouvrir(context, DetailTrajet(trajet['id'] as int, places)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        _etape('departure', 'from', Couleurs.vert),
                        const SizedBox(height: 8),
                        _etape('arrival', 'to', Couleurs.rouge),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Couleurs.jaune,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(prix(trajet['price'] as int), style: titre(18)),
                  ),
                ],
              ),
              const Divider(height: 24, color: Color(0xFFE2ECE6)),
              Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: Couleurs.vert,
                    foregroundColor: Colors.white,
                    child: Text(
                      trajet['initials'] as String,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      trajet['driver'] as String,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    libres > 1 ? '$libres places' : '1 place',
                    style: const TextStyle(
                      color: Couleurs.vert,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _etape(String heure, String lieu, Color point) => Row(
    children: [
      SizedBox(
        width: 54,
        child: Text(
          trajet[heure] as String,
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
          trajet[lieu] as String,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
    ],
  );
}
