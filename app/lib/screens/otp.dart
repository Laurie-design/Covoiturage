import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets.dart';
import 'role.dart';

class Otp extends StatefulWidget {
  const Otp({super.key, required this.jeton, required this.telephone});

  final String jeton;
  final String telephone;

  @override
  State<Otp> createState() => _OtpState();
}

class _OtpState extends State<Otp> with Envoi {
  final _code = TextEditingController();
  Timer? _minuteur;
  int _attente = 30;

  @override
  void initState() {
    super.initState();
    _demarrer();
  }

  @override
  void dispose() {
    _minuteur?.cancel();
    _code.dispose();
    super.dispose();
  }

  void _demarrer() {
    _minuteur?.cancel();
    _attente = 30;
    _minuteur = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() => _attente--);
      if (_attente <= 0) t.cancel();
    });
  }

  void _verifier() => envoyer(() async {
    final utilisateur = await Api.confirmer(widget.jeton, _code.text);
    if (mounted) remplacerTout(context, Role(utilisateur));
  });

  void _renvoyer() => envoyer(() async {
    await Api.renvoyerCode(widget.jeton);
    if (mounted) setState(_demarrer);
  });

  String get _numero => widget.telephone
      .replaceAllMapped(RegExp(r'.{2}'), (m) => '${m[0]} ')
      .trim();

  @override
  Widget build(BuildContext context) => PageCompte(
    titrePage: 'Code SMS',
    illustration: 'sms',
    contenu: [
      Text(
        '+228 $_numero',
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: Couleurs.gris,
        ),
      ),
      const SizedBox(height: 24),
      _Cases(controller: _code),
      const SizedBox(height: 12),
      Align(
        alignment: Alignment.centerLeft,
        child: _attente > 0
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'Renvoyer dans 0:${_attente.toString().padLeft(2, '0')}',
                  style: const TextStyle(
                    color: Couleurs.gris,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              )
            : Lien('Renvoyer', onPressed: _renvoyer),
      ),
    ],
    actions: [Bouton('Vérifier', onPressed: _verifier, charge: charge)],
  );
}

/// Six cases affichées sous un seul champ invisible (le collage du code fonctionne).
class _Cases extends StatelessWidget {
  const _Cases({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 60,
    child: Stack(
      children: [
        ValueListenableBuilder(
          valueListenable: controller,
          builder: (context, valeur, _) => Row(
            children: [
              for (var i = 0; i < 6; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    height: 60,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == valeur.text.length
                          ? Colors.white
                          : Couleurs.menthe,
                      borderRadius: BorderRadius.circular(14),
                      border: i == valeur.text.length
                          ? Border.all(color: Couleurs.vert, width: 2.5)
                          : null,
                    ),
                    child: Text(
                      i < valeur.text.length ? valeur.text[i] : '',
                      style: titre(24),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        Positioned.fill(
          child: Opacity(
            opacity: 0,
            child: TextField(
              controller: controller,
              autofocus: true,
              expands: true,
              maxLines: null,
              showCursor: false,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
