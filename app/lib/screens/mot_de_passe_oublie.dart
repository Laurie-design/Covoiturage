import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../widgets.dart';
import 'nouveau_mot_de_passe.dart';

class MotDePasseOublie extends StatefulWidget {
  const MotDePasseOublie({super.key});

  @override
  State<MotDePasseOublie> createState() => _MotDePasseOublieState();
}

class _MotDePasseOublieState extends State<MotDePasseOublie> with Envoi {
  final _telephone = TextEditingController();

  @override
  void dispose() {
    _telephone.dispose();
    super.dispose();
  }

  void _recevoir() => envoyer(() async {
    final jeton = await Api.motDePasseOublie(_telephone.text);
    if (mounted) ouvrir(context, NouveauMotDePasse(jeton: jeton));
  });

  @override
  Widget build(BuildContext context) => PageCompte(
    titrePage: 'Mot de passe oublié',
    illustration: 'cle',
    contenu: [Champ('Téléphone', controller: _telephone, telephone: true)],
    actions: [Bouton('Recevoir le code', onPressed: _recevoir, charge: charge)],
  );
}
