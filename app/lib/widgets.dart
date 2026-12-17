import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'api.dart';
import 'theme.dart';

/// Gabarit des écrans « Compte » : retour, titre, contenu, illustration, actions.
class PageCompte extends StatelessWidget {
  const PageCompte({
    super.key,
    required this.titrePage,
    required this.contenu,
    required this.illustration,
    required this.actions,
  });

  final String titrePage;
  final List<Widget> contenu;
  final String illustration;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              sliver: SliverList.list(
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: BoutonRetour(),
                  ),
                  const SizedBox(height: 28),
                  Text(titrePage, style: titre(34)),
                  const SizedBox(height: 28),
                  ...contenu,
                ],
              ),
            ),
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // L'illustration disparaît quand le clavier prend la place.
                    if (MediaQuery.viewInsetsOf(context).bottom == 0) ...[
                      const Spacer(),
                      SvgPicture.asset(
                        'assets/illustrations/$illustration.svg',
                        height: MediaQuery.sizeOf(context).height < 700
                            ? 110
                            : 150,
                      ),
                      const Spacer(),
                    ],
                    ...actions,
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class BoutonRetour extends StatelessWidget {
  const BoutonRetour({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Retour',
    onPressed: () => Navigator.maybePop(context),
    icon: const Icon(Icons.chevron_left, color: Couleurs.nuit),
    style: IconButton.styleFrom(
      backgroundColor: Couleurs.menthe,
      fixedSize: const Size(44, 44),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}

class Bouton extends StatelessWidget {
  const Bouton(
    this.texte, {
    super.key,
    required this.onPressed,
    this.fond = Couleurs.jaune,
    this.encre = Couleurs.nuit,
    this.charge = false,
  });

  final String texte;
  final VoidCallback onPressed;
  final Color fond;
  final Color encre;
  final bool charge;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: charge ? null : onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: fond,
      foregroundColor: encre,
      disabledBackgroundColor: fond.withValues(alpha: .6),
      minimumSize: const Size.fromHeight(58),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      textStyle: Theme.of(context).textTheme.titleMedium
          ?.copyWith(fontWeight: FontWeight.w700, fontSize: 17),
    ),
    child: charge
        ? SizedBox.square(
            dimension: 22,
            child: CircularProgressIndicator(strokeWidth: 3, color: encre),
          )
        : Text(texte),
  );
}

class Lien extends StatelessWidget {
  const Lien(this.texte, {super.key, required this.onPressed});

  final String texte;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed,
    child: Text(
      texte,
      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
    ),
  );
}

class Champ extends StatefulWidget {
  const Champ(
    this.indice, {
    super.key,
    required this.controller,
    this.telephone = false,
    this.secret = false,
    this.chiffres = 0,
  });

  final String indice;
  final TextEditingController controller;
  final bool telephone;
  final bool secret;
  final int chiffres;

  @override
  State<Champ> createState() => _ChampState();
}

class _ChampState extends State<Champ> {
  late bool _masque = widget.secret;

  @override
  Widget build(BuildContext context) {
    final numerique = widget.telephone || widget.chiffres > 0;

    return Container(
      height: 56,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Couleurs.menthe,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          if (widget.telephone)
            Container(
              height: 56,
              color: Couleurs.vert,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: const Text(
                '+228',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          Expanded(
            child: TextField(
              controller: widget.controller,
              obscureText: _masque,
              enableSuggestions: !widget.secret,
              autocorrect: false,
              keyboardType: widget.telephone
                  ? TextInputType.phone
                  : numerique
                  ? TextInputType.number
                  : TextInputType.text,
              inputFormatters: [
                if (numerique) ...[
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(
                    widget.telephone ? 8 : widget.chiffres,
                  ),
                ],
              ],
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
              decoration: InputDecoration(
                hintText: widget.indice,
                hintStyle: const TextStyle(color: Couleurs.gris),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              ),
            ),
          ),
          if (widget.secret)
            IconButton(
              tooltip: _masque
                  ? 'Afficher le mot de passe'
                  : 'Masquer le mot de passe',
              onPressed: () => setState(() => _masque = !_masque),
              icon: Icon(
                _masque
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: Couleurs.gris,
              ),
            ),
        ],
      ),
    );
  }
}

const _jours = ['lun.', 'mar.', 'mer.', 'jeu.', 'ven.', 'sam.', 'dim.'];
const _mois = [
  'janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin', //
  'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.',
];

/// « Aujourd'hui », « Demain » ou « lun. 15 déc. ».
String libelleDate(DateTime date) {
  final t = DateTime.now();
  final ecart = DateTime(
    date.year,
    date.month,
    date.day,
  ).difference(DateTime(t.year, t.month, t.day)).inDays;
  if (ecart == 0) return "Aujourd'hui";
  if (ecart == 1) return 'Demain';
  return '${_jours[date.weekday - 1]} ${date.day} ${_mois[date.month - 1]}';
}

/// 2500 devient « 2 500 F ».
String prix(int montant) =>
    '${montant.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ' ')} F';

void alerte(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Couleurs.rouge),
    );
}

/// Affiche le chargement et les erreurs d'un appel au serveur.
mixin Envoi<T extends StatefulWidget> on State<T> {
  bool charge = false;

  Future<void> envoyer(Future<void> Function() action) async {
    if (charge) return;
    FocusScope.of(context).unfocus();
    setState(() => charge = true);
    try {
      await action();
    } on ApiException catch (e) {
      if (mounted) alerte(context, e.message);
    } finally {
      if (mounted) setState(() => charge = false);
    }
  }
}

void ouvrir(BuildContext context, Widget page) =>
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));

/// Ouvre une page en vidant l'historique (après connexion ou déconnexion).
void remplacerTout(BuildContext context, Widget page) =>
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute<void>(builder: (_) => page),
      (_) => false,
    );
