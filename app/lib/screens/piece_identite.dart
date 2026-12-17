import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets.dart';

/// Envoi de la pièce d'identité : recto, verso et selfie.
class PieceIdentite extends StatefulWidget {
  const PieceIdentite({super.key});

  @override
  State<PieceIdentite> createState() => _PieceIdentiteState();
}

class _PieceIdentiteState extends State<PieceIdentite> with Envoi {
  final _photos = <String, XFile>{};

  @override
  void dispose() {
    // Les photos d'une pièce d'identité ne restent pas dans le cache.
    for (final photo in _photos.values) {
      _effacer(photo);
    }
    super.dispose();
  }

  void _effacer(XFile photo) {
    if (!kIsWeb) File(photo.path).delete().ignore();
  }

  Future<void> _prendre(String cle) async {
    var source = ImageSource.camera;
    // Le selfie se prend toujours sur le moment.
    if (cle != 'selfie') {
      final choix = await showModalBottomSheet<ImageSource>(
        context: context,
        backgroundColor: Colors.white,
        builder: (context) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('Appareil photo'),
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_outlined),
                title: const Text('Galerie'),
                onTap: () => Navigator.pop(context, ImageSource.gallery),
              ),
            ],
          ),
        ),
      );
      if (choix == null) return;
      source = choix;
    }

    try {
      final photo = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 80,
        preferredCameraDevice: cle == 'selfie'
            ? CameraDevice.front
            : CameraDevice.rear,
      );
      if (photo == null || !mounted) return;
      final ancienne = _photos[cle];
      if (ancienne != null) _effacer(ancienne);
      setState(() => _photos[cle] = photo);
    } on Exception {
      if (mounted) alerte(context, 'Photo impossible');
    }
  }

  void _envoyer() {
    if (_photos.length < 3) {
      alerte(context, 'Il faut les 3 photos');
      return;
    }
    envoyer(() async {
      await Api.envoyerIdentite(_photos);
      if (mounted) Navigator.pop(context, true);
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Align(alignment: Alignment.centerLeft, child: BoutonRetour()),
            const SizedBox(height: 28),
            Text("Pièce d'identité", style: titre(34)),
            const SizedBox(height: 28),
            Row(
              children: [
                Expanded(child: _case('front', 'Recto')),
                const SizedBox(width: 12),
                Expanded(child: _case('back', 'Verso')),
              ],
            ),
            const SizedBox(height: 28),
            _selfie(),
            const Spacer(),
            Bouton('Envoyer', onPressed: _envoyer, charge: charge),
          ],
        ),
      ),
    ),
  );

  Widget _apercu(XFile photo) => kIsWeb
      ? Image.network(photo.path, fit: BoxFit.cover)
      : Image.file(File(photo.path), fit: BoxFit.cover);

  Widget _case(String cle, String texte) {
    final photo = _photos[cle];

    return Material(
      color: Couleurs.menthe,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: photo == null ? const Color(0xFF9DB3A7) : Couleurs.vert,
          width: 2,
        ),
      ),
      child: InkWell(
        onTap: () => _prendre(cle),
        child: SizedBox(
          height: 150,
          child: photo != null
              ? Stack(
                  fit: StackFit.expand,
                  children: [_apercu(photo), const _Coche()],
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.photo_camera_outlined,
                      size: 30,
                      color: Couleurs.vert,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      texte,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _selfie() {
    final photo = _photos['selfie'];

    return Material(
      color: Couleurs.vert,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _prendre('selfie'),
        child: SizedBox(
          height: 190,
          child: Stack(
            fit: StackFit.expand,
            children: photo != null
                ? [_apercu(photo), const _Coche()]
                : [
                    Positioned(
                      right: -40,
                      top: -40,
                      child: Container(
                        width: 130,
                        height: 130,
                        decoration: const BoxDecoration(
                          color: Couleurs.jaune,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.account_circle_outlined,
                          size: 72,
                          color: Colors.white,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Selfie',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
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

class _Coche extends StatelessWidget {
  const _Coche();

  @override
  Widget build(BuildContext context) => const Positioned(
    right: 8,
    top: 8,
    child: CircleAvatar(
      radius: 14,
      backgroundColor: Couleurs.vert,
      child: Icon(Icons.check, size: 18, color: Colors.white),
    ),
  );
}
