import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../widgets.dart';
import 'bienvenue.dart';
import 'connexion.dart';

class NouveauMotDePasse extends StatefulWidget {
  const NouveauMotDePasse({super.key, required this.jeton});

  final String jeton;

  @override
  State<NouveauMotDePasse> createState() => _NouveauMotDePasseState();
}

class _NouveauMotDePasseState extends State<NouveauMotDePasse> with Envoi {
  final _code = TextEditingController();
  final _motDePasse = TextEditingController();
  final _confirmation = TextEditingController();

  @override
  void dispose() {
    for (final c in [_code, _motDePasse, _confirmation]) {
      c.dispose();
    }
    super.dispose();
  }

  void _valider() {
    if (_motDePasse.text != _confirmation.text) {
      alerte(context, 'Mots de passe différents');
      return;
    }
    envoyer(() async {
      await Api.reinitialiser(widget.jeton, _code.text, _motDePasse.text);
      if (!mounted) return;
      final navigation = Navigator.of(context);
      navigation.pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const Bienvenue()),
        (_) => false,
      );
      navigation.push(
        MaterialPageRoute<void>(builder: (_) => const Connexion()),
      );
    });
  }

  @override
  Widget build(BuildContext context) => PageCompte(
    titrePage: 'Nouveau mot de passe',
    illustration: 'bouclier',
    contenu: [
      Champ('Code SMS', controller: _code, chiffres: 6),
      const SizedBox(height: 12),
      Champ('Nouveau mot de passe', controller: _motDePasse, secret: true),
      const SizedBox(height: 12),
      Champ('Confirmer', controller: _confirmation, secret: true),
    ],
    actions: [Bouton('Valider', onPressed: _valider, charge: charge)],
  );
}
