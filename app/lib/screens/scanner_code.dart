import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../theme.dart';
import 'passager_valide.dart';

/// Le conducteur scanne le QR code de chaque passager. L'écran reste ouvert
/// pour enchaîner les passagers ; il renvoie `true` si au moins un est vérifié.
class ScannerCode extends StatefulWidget {
  const ScannerCode(this.trajet, {super.key});

  final int trajet;

  @override
  State<ScannerCode> createState() => _ScannerCodeState();
}

class _ScannerCodeState extends State<ScannerCode> {
  final _camera = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _occupe = false;
  bool _verifie = false;
  String? _message; // erreur
  Map<String, dynamic>? _passager; // code accepté

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  Future<void> _lu(BarcodeCapture capture) async {
    if (_occupe) return;
    final code = capture.barcodes
        .map((b) => b.rawValue)
        .whereType<String>()
        .firstOrNull;
    if (code == null) return;

    _occupe = true;
    try {
      final p = await Api.verifierCode(widget.trajet, code);
      _verifie = true;
      // La caméra attend que le conducteur touche « Suivant ».
      if (mounted) {
        setState(() {
          _passager = p;
          _message = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _message = e.message);
      await Future<void>.delayed(const Duration(seconds: 2));
      _occupe = false;
    }
  }

  void _suivant() {
    final p = _passager!;
    if ((p['checked_count'] as int) >= (p['passengers_count'] as int)) {
      Navigator.pop(context, true);
      return;
    }
    setState(() => _passager = null);
    _occupe = false;
  }

  @override
  Widget build(BuildContext context) => PopScope<bool>(
    canPop: false,
    onPopInvokedWithResult: (ok, _) {
      if (!ok) Navigator.pop(context, _verifie);
    },
    child: Scaffold(
      backgroundColor: Couleurs.nuit,
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _camera,
            onDetect: _lu,
            errorBuilder: (context, erreur) => const Center(
              child: Text(
                'Caméra indisponible',
                style: TextStyle(color: Colors.white, fontSize: 18),
              ),
            ),
          ),
          Center(
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                border: Border.all(color: Couleurs.jaune, width: 4),
                borderRadius: BorderRadius.circular(28),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Align(
                alignment: Alignment.topLeft,
                child: IconButton(
                  tooltip: 'Fermer',
                  onPressed: () => Navigator.pop(context, _verifie),
                  icon: const Icon(Icons.close, color: Colors.white),
                  style: IconButton.styleFrom(
                    backgroundColor: Couleurs.nuit,
                    fixedSize: const Size(44, 44),
                  ),
                ),
              ),
            ),
          ),
          if (_message != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: 40,
              child: SafeArea(
                child: Container(
                  height: 64,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Couleurs.rouge,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, color: Colors.white),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          _message!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (_passager != null) PassagerValide(_passager!, onSuite: _suivant),
        ],
      ),
    ),
  );
}
