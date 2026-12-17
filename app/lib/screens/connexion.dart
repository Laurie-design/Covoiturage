import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../widgets.dart';
import 'accueil.dart';
import 'inscription.dart';
import 'mot_de_passe_oublie.dart';

class Connexion extends StatefulWidget {
  const Connexion({super.key});

  @override
  State<Connexion> createState() => _ConnexionState();
}

class _ConnexionState extends State<Connexion> with Envoi {
  final _telephone = TextEditingController();
  final _motDePasse = TextEditingController();

  @override
  void dispose() {
    _telephone.dispose();
    _motDePasse.dispose();
    super.dispose();
  }

  void _valider() => envoyer(() async {
    final utilisateur = await Api.connecter(_telephone.text, _motDePasse.text);
    if (mounted) remplacerTout(context, Accueil(utilisateur));
  });

  @override
  Widget build(BuildContext context) => PageCompte(
    titrePage: 'Connexion',
    illustration: 'voiture',
    contenu: [
      Champ('Téléphone', controller: _telephone, telephone: true),
      const SizedBox(height: 12),
      Champ('Mot de passe', controller: _motDePasse, secret: true),
      Align(
        alignment: Alignment.centerRight,
        child: Lien(
          'Mot de passe oublié ?',
          onPressed: () => ouvrir(context, const MotDePasseOublie()),
        ),
      ),
    ],
    actions: [
      Bouton('Se connecter', onPressed: _valider, charge: charge),
      const SizedBox(height: 16),
      Lien(
        'Créer un compte',
        onPressed: () => ouvrir(context, const Inscription()),
      ),
    ],
  );
}
