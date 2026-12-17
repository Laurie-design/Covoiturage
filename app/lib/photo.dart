import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Photo d'un document : caméra ou galerie, réduite avant l'envoi.
Future<XFile?> prendrePhoto(BuildContext context) async {
  final source = await showModalBottomSheet<ImageSource>(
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
  if (source == null) return null;

  return ImagePicker().pickImage(
    source: source,
    maxWidth: 1600,
    maxHeight: 1600,
    imageQuality: 80,
  );
}

/// Les photos de documents ne restent pas dans le cache de l'appareil.
void effacerPhoto(XFile photo) {
  if (!kIsWeb) File(photo.path).delete().ignore();
}

/// Case à toucher pour ajouter une photo ; affiche l'aperçu une fois prise.
class BoitePhoto extends StatelessWidget {
  const BoitePhoto({
    super.key,
    required this.texte,
    required this.photo,
    required this.onTap,
    this.hauteur = 150,
  });

  final String texte;
  final XFile? photo;
  final VoidCallback onTap;
  final double hauteur;

  @override
  Widget build(BuildContext context) {
    final p = photo;

    return Material(
      color: Couleurs.menthe,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: p == null ? const Color(0xFF9DB3A7) : Couleurs.vert,
          width: 2,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: hauteur,
          width: double.infinity,
          child: p != null
              ? Stack(
                  fit: StackFit.expand,
                  children: [
                    kIsWeb
                        ? Image.network(p.path, fit: BoxFit.cover)
                        : Image.file(File(p.path), fit: BoxFit.cover),
                    const Positioned(
                      right: 8,
                      top: 8,
                      child: CircleAvatar(
                        radius: 14,
                        backgroundColor: Couleurs.vert,
                        child: Icon(Icons.check, size: 18, color: Colors.white),
                      ),
                    ),
                  ],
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
}
