import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../photo.dart';
import '../theme.dart';
import '../widgets.dart';

/// Envoi du permis de conduire : recto et verso.
class Permis extends StatefulWidget {
  const Permis({super.key});

  @override
  State<Permis> createState() => _PermisState();
}

class _PermisState extends State<Permis> with Envoi {
  final _photos = <String, XFile>{};

  @override
  void dispose() {
    _photos.values.forEach(effacerPhoto);
    super.dispose();
  }

  Future<void> _prendre(String cle) async {
    try {
      final photo = await prendrePhoto(context);
      if (photo == null || !mounted) return;
      final ancienne = _photos[cle];
      if (ancienne != null) effacerPhoto(ancienne);
      setState(() => _photos[cle] = photo);
    } on Exception {
      if (mounted) alerte(context, 'Photo impossible');
    }
  }

  void _envoyer() {
    if (_photos.length < 2) {
      alerte(context, 'Il faut les 2 photos');
      return;
    }
    envoyer(() async {
      await Api.envoyerDocument('license', photos: _photos);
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
            Text('Permis de conduire', style: titre(34)),
            const SizedBox(height: 28),
            Container(
              height: 150,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: Couleurs.vert,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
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
                  const Icon(
                    Icons.badge_outlined,
                    size: 80,
                    color: Colors.white,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: BoitePhoto(
                    texte: 'Recto',
                    photo: _photos['front'],
                    onTap: () => _prendre('front'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: BoitePhoto(
                    texte: 'Verso',
                    photo: _photos['back'],
                    onTap: () => _prendre('back'),
                  ),
                ),
              ],
            ),
            const Spacer(),
            Bouton('Envoyer', onPressed: _envoyer, charge: charge),
          ],
        ),
      ),
    ),
  );
}
