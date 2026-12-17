import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../photo.dart';
import '../theme.dart';
import '../widgets.dart';

/// Envoi du véhicule : photo, marque, modèle, plaque, couleur, places.
class Vehicule extends StatefulWidget {
  const Vehicule({super.key});

  @override
  State<Vehicule> createState() => _VehiculeState();
}

class _VehiculeState extends State<Vehicule> with Envoi {
  final _marque = TextEditingController();
  final _modele = TextEditingController();
  final _plaque = TextEditingController();
  final _couleur = TextEditingController();
  XFile? _photo;
  int _places = 4;

  @override
  void dispose() {
    for (final c in [_marque, _modele, _plaque, _couleur]) {
      c.dispose();
    }
    final p = _photo;
    if (p != null) effacerPhoto(p);
    super.dispose();
  }

  Future<void> _prendre() async {
    try {
      final photo = await prendrePhoto(context);
      if (photo == null || !mounted) return;
      final ancienne = _photo;
      if (ancienne != null) effacerPhoto(ancienne);
      setState(() => _photo = photo);
    } on Exception {
      if (mounted) alerte(context, 'Photo impossible');
    }
  }

  void _envoyer() {
    final champs = {
      'brand': _marque.text.trim(),
      'model': _modele.text.trim(),
      'plate': _plaque.text.trim().toUpperCase(),
      'color': _couleur.text.trim(),
    };
    final photo = _photo;
    if (photo == null || champs.values.any((v) => v.isEmpty)) {
      alerte(context, 'Photo et infos à remplir');
      return;
    }
    envoyer(() async {
      await Api.envoyerDocument(
        'vehicle',
        photos: {'photo': photo},
        champs: {...champs, 'seats': '$_places'},
      );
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
            Text('Mon véhicule', style: titre(34)),
            const SizedBox(height: 24),
            BoitePhoto(
              texte: 'Photo',
              photo: _photo,
              onTap: _prendre,
              hauteur: 170,
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(child: Champ('Marque', controller: _marque)),
                const SizedBox(width: 12),
                Expanded(child: Champ('Modèle', controller: _modele)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: Champ('Plaque', controller: _plaque)),
                const SizedBox(width: 12),
                Expanded(child: Champ('Couleur', controller: _couleur)),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Places',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
                _pas(Icons.remove, 'Une place de moins', () {
                  if (_places > 1) setState(() => _places--);
                }),
                SizedBox(
                  width: 48,
                  child: Text(
                    '$_places',
                    textAlign: TextAlign.center,
                    style: titre(24),
                  ),
                ),
                _pas(Icons.add, 'Une place de plus', () {
                  if (_places < 8) setState(() => _places++);
                }),
              ],
            ),
            const SizedBox(height: 32),
            Bouton('Envoyer', onPressed: _envoyer, charge: charge),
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
