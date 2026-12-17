import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets.dart';
import 'passager_valide.dart';
import 'scanner_code.dart';

/// Passagers d'un trajet publié, et vérification de leur code au départ.
class ConducteurDetail extends StatefulWidget {
  const ConducteurDetail(this.trajet, {super.key});

  final Map<String, dynamic> trajet;

  @override
  State<ConducteurDetail> createState() => _ConducteurDetailState();
}

class _ConducteurDetailState extends State<ConducteurDetail> {
  late Future<Map<String, dynamic>> _detail = Api.detailConducteur(
    widget.trajet['id'] as int,
  );

  void _recharger() => setState(
    () => _detail = Api.detailConducteur(widget.trajet['id'] as int),
  );

  Future<void> _scanner() async {
    final verifie = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ScannerCode(widget.trajet['id'] as int),
      ),
    );
    if (verifie == true && mounted) _recharger();
  }

  Future<void> _saisirCode() async {
    final code = await showDialog<String>(
      context: context,
      builder: (_) => const _DialogueCode(),
    );
    if (code == null || code.isEmpty || !mounted) return;

    try {
      final p = await Api.verifierCode(widget.trajet['id'] as int, code);
      if (!mounted) return;
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (page) =>
              PassagerValide(p, onSuite: () => Navigator.pop(page)),
        ),
      );
      if (mounted) _recharger();
    } on ApiException catch (e) {
      if (mounted) alerte(context, e.message);
    }
  }

  Future<void> _appeler(String telephone) async {
    final ok = await launchUrl(Uri(scheme: 'tel', path: telephone));
    if (!ok && mounted) alerte(context, 'Appel impossible');
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.trajet;
    final date = DateTime.parse(t['date'] as String);

    return Scaffold(
      backgroundColor: Couleurs.menthe,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            clipBehavior: Clip.antiAlias,
            decoration: const BoxDecoration(
              color: Couleurs.vert,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
            ),
            child: Stack(
              children: [
                Positioned(
                  right: -70,
                  bottom: -90,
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
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        IconButton(
                          tooltip: 'Retour',
                          onPressed: () => Navigator.maybePop(context),
                          icon: const Icon(
                            Icons.chevron_left,
                            color: Colors.white,
                          ),
                          style: IconButton.styleFrom(
                            backgroundColor: Couleurs.nuit,
                            fixedSize: const Size(44, 44),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          '${libelleDate(date)} · ${t['departure']}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${t['from_city']} → ${t['to_city']}',
                          style: titre(28, couleur: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder(
              future: _detail,
              builder: (context, s) {
                if (s.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (s.hasError) {
                  return Center(
                    child: Lien('Réessayer', onPressed: _recharger),
                  );
                }
                final passagers = (s.data!['passengers'] as List)
                    .cast<Map<String, dynamic>>();
                final libres = s.data!['seats_left'] as int;

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    for (final p in passagers) ...[
                      _Passager(
                        p,
                        onAppel: () => _appeler(p['phone'] as String),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (libres > 0)
                      Container(
                        height: 56,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: const Color(0xFF9DB3A7),
                            width: 2,
                          ),
                        ),
                        child: Text(
                          '$libres place${libres > 1 ? 's' : ''} libre${libres > 1 ? 's' : ''}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Couleurs.gris,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Bouton('Scanner un code', onPressed: _scanner),
                  const SizedBox(height: 10),
                  Bouton(
                    'Vérifier un code',
                    onPressed: _saisirCode,
                    fond: Couleurs.nuit,
                    encre: Colors.white,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Passager extends StatelessWidget {
  const _Passager(this.p, {required this.onAppel});

  final Map<String, dynamic> p;
  final VoidCallback onAppel;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
    ),
    child: Row(
      children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: Couleurs.vert,
          child: Text(
            p['initials'] as String,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                p['name'] as String,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if ((p['seats'] as int) > 1)
                Text(
                  '${p['seats']} places',
                  style: const TextStyle(fontSize: 13, color: Couleurs.gris),
                ),
            ],
          ),
        ),
        if (p['checked'] == true)
          const Padding(
            padding: EdgeInsets.only(right: 8),
            child: Icon(
              Icons.verified,
              color: Couleurs.vert,
              semanticLabel: 'Code vérifié',
            ),
          ),
        IconButton(
          tooltip: 'Appeler ${p['name']}',
          onPressed: onAppel,
          icon: const Icon(Icons.phone, color: Couleurs.nuit),
          style: IconButton.styleFrom(
            backgroundColor: Couleurs.jaune,
            fixedSize: const Size(44, 44),
          ),
        ),
      ],
    ),
  );
}

/// Fenêtre de saisie du code. Elle possède son champ : il est libéré
/// avec elle, jamais pendant qu'elle se ferme.
class _DialogueCode extends StatefulWidget {
  const _DialogueCode();

  @override
  State<_DialogueCode> createState() => _DialogueCodeState();
}

class _DialogueCodeState extends State<_DialogueCode> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _valider() => Navigator.pop(context, _controller.text.trim());

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Code', style: titre(22)),
    content: TextField(
      controller: _controller,
      autofocus: true,
      textCapitalization: TextCapitalization.characters,
      autocorrect: false,
      enableSuggestions: false,
      maxLength: 8,
      onSubmitted: (_) => _valider(),
      decoration: const InputDecoration(hintText: 'TP-XXXXX'),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      TextButton(onPressed: _valider, child: const Text('Vérifier')),
    ],
  );
}
