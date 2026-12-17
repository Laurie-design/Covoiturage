import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets.dart';
import 'accueil.dart';
import 'avis.dart';
import 'facture.dart';

/// Réservations payées du passager : à venir ou passées.
class MesTrajets extends StatefulWidget {
  const MesTrajets({super.key});

  @override
  State<MesTrajets> createState() => _MesTrajetsState();
}

class _MesTrajetsState extends State<MesTrajets> {
  bool _passes = false;
  late Future<List<Map<String, dynamic>>> _liste = Api.reservations(
    passes: false,
  );

  void _charger({required bool passes}) => setState(() {
    _passes = passes;
    _liste = Api.reservations(passes: passes);
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Couleurs.menthe,
    bottomNavigationBar: MenuBas(
      actif: 1,
      onTap: (i) => ouvrirOnglet(context, actif: 1, cible: i),
    ),
    body: SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 28, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                  final erreur = s.error;
                  return _Vide(
                    erreur is ApiException ? erreur.message : 'Erreur',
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
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    itemCount: liste.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, i) => _passes
                        ? _CartePassee(
                            liste[i],
                            onNote: () => _charger(passes: true),
                          )
                        : _CarteAVenir(liste[i]),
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

String _heure(Map<String, dynamic> r) => r['departure'] as String;

class _CarteAVenir extends StatelessWidget {
  const _CarteAVenir(this.r);

  final Map<String, dynamic> r;

  @override
  Widget build(BuildContext context) {
    final date = DateTime.parse(r['date'] as String);
    final couleur = (r['id'] as int).isEven ? Couleurs.vert : Couleurs.rouge;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => ouvrir(context, Facture(r)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${libelleDate(date)} · ${_heure(r)}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Couleurs.vert,
                    ),
                  ),
                  Container(
                    height: 30,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Couleurs.nuit,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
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
              const SizedBox(height: 14),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      r['from_city'] as String,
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
                      r['to_city'] as String,
                      overflow: TextOverflow.ellipsis,
                      style: titre(22),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(height: 1, color: Color(0xFFE2ECE6)),
              const SizedBox(height: 12),
              Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: couleur,
                    child: Text(
                      r['initials'] as String,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      r['driver'] as String,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    prix(r['amount'] as int),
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

class _CartePassee extends StatelessWidget {
  const _CartePassee(this.r, {required this.onNote});

  final Map<String, dynamic> r;
  final VoidCallback onNote;

  @override
  Widget build(BuildContext context) {
    final date = DateTime.parse(r['date'] as String);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => ouvrir(context, Facture(r, avecQr: false)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${r['from_city']} → ${r['to_city']}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${libelleDate(date)} · ${r['driver']}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Couleurs.gris,
                      ),
                    ),
                  ],
                ),
              ),
              if (r['reviewed'] == true)
                const Icon(Icons.chevron_right, color: Couleurs.gris)
              else
                TextButton(
                  onPressed: () async {
                    final fait = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(builder: (_) => Avis(r)),
                    );
                    if (fait == true) onNote();
                  },
                  style: TextButton.styleFrom(
                    backgroundColor: Couleurs.jaune,
                    foregroundColor: Couleurs.nuit,
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: const Text('Noter'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
