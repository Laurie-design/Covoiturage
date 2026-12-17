import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'screens/accueil.dart';
import 'screens/bienvenue.dart';
import 'theme.dart';

void main() => runApp(const TransPorto());

class TransPorto extends StatefulWidget {
  const TransPorto({super.key});

  @override
  State<TransPorto> createState() => _TransPortoState();
}

class _TransPortoState extends State<TransPorto> {
  final _session = Api.moi();

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'TransPorto',
    debugShowCheckedModeBanner: false,
    theme: construireTheme(),
    home: FutureBuilder(
      future: _session,
      builder: (context, s) {
        if (s.connectionState != ConnectionState.done) {
          return const ColoredBox(color: Couleurs.vert);
        }
        return s.data == null ? const Bienvenue() : Accueil(s.data!);
      },
    ),
  );
}
