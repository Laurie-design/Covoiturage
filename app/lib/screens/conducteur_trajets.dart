import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets.dart';
import 'conducteur_detail.dart';
import 'publier_trajet.dart';

/// Trajets publiés par le conducteur : à venir ou passés.
class ConducteurTrajets extends StatefulWidget {
  const ConducteurTrajets({super.key});

  @override
  State<ConducteurTrajets> createState() => _ConducteurTrajetsState();
}

class _ConducteurTrajetsState extends State<ConducteurTrajets> {
  bool _passes = false;
  late Future<List<Map<String, dynamic>>> _liste = Api.trajetsConducteur(
    passes: false,
  );

  void _charger({required bool passes}) => setState(() {
    _passes = passes;
    _liste = Api.trajetsConducteur(passes: passes);
  });

  Future<void> _publier() async {
    final publie = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const PublierTrajet()),
    );
    if (publie == true && mounted) {
      alerte(context, 'Trajet publié');
      _charger(passes: false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Couleurs.menthe,
    floatingActionButton: FloatingActionButton(
      tooltip: 'Nouveau trajet',
      onPressed: _publier,
      backgroundColor: Couleurs.jaune,
      foregroundColor: Couleurs.nuit,
      child: const Icon(Icons.add),
    ),
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BoutonRetour(),
                const SizedBox(height: 16),
                Text('Mes trajets', style: titre(34)),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      _onglet(
                        'À venir',
                        !_passes,
                        () => _charger(passes: false),
                      ),
                      _onglet('Passés', _passes, () => _charger(passes: true)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder(
              future: _liste,
              builder: (context, s) {
                if (s.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (s.hasError) {
                  final e = s.error;
                  return _Vide(
                    e is ApiException ? e.message : 'Erreur',
                    action: Lien(
                      'Réessayer',
                      onPressed: () => _charger(passes: _passes),
                    ),
                  );
                }
                final liste = s.data!;
                if (liste.isEmpty) return const _Vide('Aucun trajet');
                return RefreshIndicator(
                  onRefresh: () async => _charger(passes: _passes),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                    itemCount: liste.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, i) => _Carte(
                      liste[i],
                      onRetour: () => _charger(passes: _passes),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    ),
  );

  Widget _onglet(String texte, bool actif, VoidCallback onTap) => Expanded(
    child: TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        backgroundColor: actif ? Couleurs.vert : Colors.transparent,
        foregroundColor: actif ? Colors.white : Couleurs.nuit,
        minimumSize: const Size.fromHeight(44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: TextStyle(
          fontSize: 15,
          fontWeight: actif ? FontWeight.w700 : FontWeight.w600,
        ),
      ),
      child: Text(texte),
    ),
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

class _Carte extends StatelessWidget {
  const _Carte(this.t, {required this.onRetour});

  final Map<String, dynamic> t;
  final VoidCallback onRetour;

  @override
  Widget build(BuildContext context) {
    final total = t['seats_total'] as int;
    final reserve = t['booked'] as int;
    final complet = (t['seats_left'] as int) == 0;
    final date = DateTime.parse(t['date'] as String);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () async {
          await Navigator.push<void>(
            context,
            MaterialPageRoute(builder: (_) => ConducteurDetail(t)),
          );
          onRetour();
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${libelleDate(date)} · ${t['departure']}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Couleurs.vert,
                    ),
                  ),
                  if (complet)
                    Container(
                      height: 28,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Couleurs.jaune,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'Complet',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      t['from_city'] as String,
                      overflow: TextOverflow.ellipsis,
                      style: titre(22),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10),
                    child: Icon(
                      Icons.arrow_forward,
                      size: 22,
                      color: Couleurs.rouge,
                    ),
                  ),
                  Flexible(
                    child: Text(
                      t['to_city'] as String,
                      overflow: TextOverflow.ellipsis,
                      style: titre(22),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Semantics(
                    label: '$reserve sur $total places',
                    child: Row(
                      children: [
                        for (var i = 0; i < total; i++)
                          Container(
                            width: 12,
                            height: 12,
                            margin: const EdgeInsets.only(right: 4),
                            decoration: BoxDecoration(
                              color: i < reserve
                                  ? Couleurs.vert
                                  : const Color(0xFFE2ECE6),
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '$reserve/$total',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF4D5E55),
                      ),
                    ),
                  ),
                  Text(
                    prix(t['total'] as int),
                    style: const TextStyle(
                      fontSize: 15,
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
}
