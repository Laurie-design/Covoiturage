import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../widgets.dart';
import 'connexion.dart';
import 'otp.dart';

class Inscription extends StatefulWidget {
  const Inscription({super.key});

  @override
  State<Inscription> createState() => _InscriptionState();
}

class _InscriptionState extends State<Inscription> with Envoi {
  final _prenom = TextEditingController();
  final _nom = TextEditingController();
  final _telephone = TextEditingController();
  final _motDePasse = TextEditingController();

  @override
  void dispose() {
    for (final c in [_prenom, _nom, _telephone, _motDePasse]) {
      c.dispose();
    }
    super.dispose();
  }

  void _continuer() => envoyer(() async {
    final jeton = await Api.inscrire(
      _prenom.text.trim(),
      _nom.text.trim(),
      _telephone.text,
      _motDePasse.text,
    );
    if (mounted) ouvrir(context, Otp(jeton: jeton, telephone: _telephone.text));
  });

  @override
  Widget build(BuildContext context) => PageCompte(
    titrePage: 'Créer un compte',
    illustration: 'trajet',
    contenu: [
      Row(
        children: [
          Expanded(child: Champ('Prénom', controller: _prenom)),
          const SizedBox(width: 10),
          Expanded(child: Champ('Nom', controller: _nom)),
        ],
      ),
      const SizedBox(height: 12),
      Champ('Téléphone', controller: _telephone, telephone: true),
      const SizedBox(height: 12),
      Champ('Mot de passe', controller: _motDePasse, secret: true),
    ],
    actions: [
      Bouton('Continuer', onPressed: _continuer, charge: charge),
      const SizedBox(height: 16),
      Lien(
        "J'ai déjà un compte",
        onPressed: () => ouvrir(context, const Connexion()),
      ),
    ],
  );
}
