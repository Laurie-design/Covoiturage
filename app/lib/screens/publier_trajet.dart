import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets.dart';

/// Le conducteur publie un trajet.
class PublierTrajet extends StatefulWidget {
  const PublierTrajet({super.key});

  @override
  State<PublierTrajet> createState() => _PublierTrajetState();
}

class _PublierTrajetState extends State<PublierTrajet> with Envoi {
  final _depart = TextEditingController(text: 'Lomé, ');
  final _arrivee = TextEditingController();
  final _prix = TextEditingController();
  int _ecart = 1; // jours après aujourd'hui
  TimeOfDay _heure = const TimeOfDay(hour: 7, minute: 30);
  TimeOfDay _heureArrivee = const TimeOfDay(hour: 9, minute: 30);
  int _places = 3;
  bool _clim = false;
  bool _bagage = false;
  bool _nonFumeur = false;

  @override
  void dispose() {
    _depart.dispose();
    _arrivee.dispose();
    _prix.dispose();
    super.dispose();
  }

  DateTime _date(int ecart) {
    final t = DateTime.now();
    return DateTime(t.year, t.month, t.day + ecart);
  }

  Future<void> _choisirDate() async {
    final i = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.white,
      builder: (context) => SafeArea(
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: 30,
          itemBuilder: (context, i) => ListTile(
            title: Text(
              libelleDate(_date(i)),
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            onTap: () => Navigator.pop(context, i),
          ),
        ),
      ),
    );
    if (i != null) setState(() => _ecart = i);
  }

  Future<TimeOfDay?> _choisirHeure(TimeOfDay initiale) => showTimePicker(
    context: context,
    initialTime: initiale,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
      child: child!,
    ),
  );

  String _hhmm(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  /// « Lomé, Adidogomé » devient (« Lomé », « Adidogomé »).
  (String, String)? _lieu(String saisie) {
    final i = saisie.indexOf(',');
    if (i < 0) return null;
    final ville = saisie.substring(0, i).trim();
    final lieu = saisie.substring(i + 1).trim();
    return ville.isEmpty || lieu.isEmpty ? null : (ville, lieu);
  }

  String _horodatage(DateTime jour, TimeOfDay t) =>
      '${jour.year.toString().padLeft(4, '0')}-'
      '${jour.month.toString().padLeft(2, '0')}-'
      '${jour.day.toString().padLeft(2, '0')} ${_hhmm(t)}';

  void _publier() {
    final depart = _lieu(_depart.text);
    final arrivee = _lieu(_arrivee.text);
    final prix = int.tryParse(_prix.text.replaceAll(' ', ''));
    if (depart == null || arrivee == null) {
      alerte(context, 'Ville, lieu');
      return;
    }
    if (prix == null || prix <= 0) {
      alerte(context, 'Prix ?');
      return;
    }
    final jour = _date(_ecart);
    // Une arrivée avant le départ veut dire le lendemain.
    final avant =
        _heureArrivee.hour * 60 + _heureArrivee.minute <=
        _heure.hour * 60 + _heure.minute;
    final jourArrivee = avant ? _date(_ecart + 1) : jour;

    envoyer(() async {
      await Api.publier({
        'origin_city': depart.$1,
        'origin_place': depart.$2,
        'destination_city': arrivee.$1,
        'destination_place': arrivee.$2,
        'departs_at': _horodatage(jour, _heure),
        'arrives_at': _horodatage(jourArrivee, _heureArrivee),
        'seats': _places,
        'price': prix,
        'air_conditioned': _clim,
        'luggage': _bagage,
        'non_smoking': _nonFumeur,
      });
      if (mounted) Navigator.pop(context, true);
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Align(alignment: Alignment.centerLeft, child: BoutonRetour()),
            const SizedBox(height: 28),
            Text('Nouveau trajet', style: titre(34)),
            const SizedBox(height: 24),
            _AvecPoint(Couleurs.vert, Champ('Départ', controller: _depart)),
            const SizedBox(height: 12),
            _AvecPoint(Couleurs.rouge, Champ('Arrivée', controller: _arrivee)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _Choix(
                    Icons.calendar_today_outlined,
                    libelleDate(_date(_ecart)),
                    _choisirDate,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _Choix(Icons.schedule, _hhmm(_heure), () async {
                    final t = await _choisirHeure(_heure);
                    if (t != null) setState(() => _heure = t);
                  }),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _Choix(
              Icons.flag_outlined,
              'Arrivée ${_hhmm(_heureArrivee)}',
              () async {
                final t = await _choisirHeure(_heureArrivee);
                if (t != null) setState(() => _heureArrivee = t);
              },
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                _pas(Icons.remove, 'Une place de moins', () {
                  if (_places > 1) setState(() => _places--);
                }),
                SizedBox(
                  width: 72,
                  child: Column(
                    children: [
                      Text('$_places', style: titre(26)),
                      const Text(
                        'places',
                        style: TextStyle(fontSize: 12, color: Couleurs.gris),
                      ),
                    ],
                  ),
                ),
                _pas(Icons.add, 'Une place de plus', () {
                  if (_places < 8) setState(() => _places++);
                }),
                const SizedBox(width: 16),
                Expanded(child: _PrixChamp(_prix)),
              ],
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _Option('Clim', _clim, () => setState(() => _clim = !_clim)),
                _Option(
                  'Bagage',
                  _bagage,
                  () => setState(() => _bagage = !_bagage),
                ),
                _Option(
                  'Non-fumeur',
                  _nonFumeur,
                  () => setState(() => _nonFumeur = !_nonFumeur),
                ),
              ],
            ),
            const SizedBox(height: 32),
            Bouton('Publier', onPressed: _publier, charge: charge),
          ],
        ),
      ),
    ),
  );

  Widget _pas(IconData icone, String libelle, VoidCallback onTap) => IconButton(
    tooltip: libelle,
    onPressed: onTap,
    icon: Icon(icone, color: Couleurs.nuit),
    style: IconButton.styleFrom(
      backgroundColor: Couleurs.menthe,
      fixedSize: const Size(48, 48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}

class _AvecPoint extends StatelessWidget {
  const _AvecPoint(this.couleur, this.champ);

  final Color couleur;
  final Widget champ;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(color: couleur, shape: BoxShape.circle),
      ),
      const SizedBox(width: 12),
      Expanded(child: champ),
    ],
  );
}

class _Choix extends StatelessWidget {
  const _Choix(this.icone, this.texte, this.onTap);

  final IconData icone;
  final String texte;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Couleurs.menthe,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: SizedBox(
        height: 56,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icone, size: 20, color: Couleurs.vert),
            const SizedBox(width: 8),
            Text(
              texte,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    ),
  );
}

class _PrixChamp extends StatelessWidget {
  const _PrixChamp(this.controller);

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) => Container(
    height: 56,
    padding: const EdgeInsets.only(left: 16, right: 16),
    decoration: BoxDecoration(
      color: Couleurs.jaune,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            textAlign: TextAlign.right,
            style: titre(22),
            decoration: const InputDecoration(
              hintText: 'Prix',
              border: InputBorder.none,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text('F', style: titre(22)),
      ],
    ),
  );
}

class _Option extends StatelessWidget {
  const _Option(this.texte, this.actif, this.onTap);

  final String texte;
  final bool actif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    toggled: actif,
    button: true,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: actif ? Couleurs.vert : Couleurs.menthe,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          texte,
          style: TextStyle(
            fontSize: 14,
            fontWeight: actif ? FontWeight.w700 : FontWeight.w600,
            color: actif ? Colors.white : Couleurs.nuit,
          ),
        ),
      ),
    ),
  );
}
