import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets.dart';

/// Le passager note le conducteur après le trajet.
class Avis extends StatefulWidget {
  const Avis(this.reservation, {super.key});

  final Map<String, dynamic> reservation;

  @override
  State<Avis> createState() => _AvisState();
}

class _AvisState extends State<Avis> with Envoi {
  static const _tags = [
    ('punctual', 'Ponctuel'),
    ('careful', 'Prudent'),
    ('clean', 'Voiture propre'),
    ('friendly', 'Sympa'),
  ];

  final _commentaire = TextEditingController();
  final _choisis = <String>{};
  int _note = 4;

  @override
  void dispose() {
    _commentaire.dispose();
    super.dispose();
  }

  void _envoyer() => envoyer(() async {
    await Api.noter(
      reservation: widget.reservation['id'] as int,
      note: _note,
      tags: _choisis.toList(),
      commentaire: _commentaire.text.trim(),
    );
    if (mounted) Navigator.pop(context, true);
  });

  @override
  Widget build(BuildContext context) {
    final r = widget.reservation;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: BoutonRetour(),
              ),
              const SizedBox(height: 26),
              Center(
                child: Container(
                  width: 88,
                  height: 88,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Couleurs.vert,
                    shape: BoxShape.circle,
                    border: Border.all(color: Couleurs.jaune, width: 6),
                  ),
                  child: Text(
                    r['initials'] as String,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Center(child: Text(r['driver'] as String, style: titre(30))),
              const SizedBox(height: 26),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var n = 1; n <= 5; n++)
                    IconButton(
                      tooltip: '$n étoile${n > 1 ? 's' : ''}',
                      onPressed: () => setState(() => _note = n),
                      iconSize: 44,
                      constraints: const BoxConstraints.tightFor(
                        width: 56,
                        height: 56,
                      ),
                      icon: Icon(
                        Icons.star_rounded,
                        color: n <= _note
                            ? Couleurs.jaune
                            : const Color(0xFFE2ECE6),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 26),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (cle, texte) in _tags)
                    _Pastille(
                      texte,
                      choisi: _choisis.contains(cle),
                      onTap: () => setState(
                        () => _choisis.contains(cle)
                            ? _choisis.remove(cle)
                            : _choisis.add(cle),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 26),
              TextField(
                controller: _commentaire,
                maxLength: 300,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: 'Un mot ? (facultatif)',
                  counterText: '',
                  filled: true,
                  fillColor: Couleurs.menthe,
                  contentPadding: const EdgeInsets.all(16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 32),
              Bouton('Envoyer', onPressed: _envoyer, charge: charge),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pastille extends StatelessWidget {
  const _Pastille(this.texte, {required this.choisi, required this.onTap});

  final String texte;
  final bool choisi;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: choisi,
    button: true,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: choisi ? Couleurs.vert : Couleurs.menthe,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          texte,
          style: TextStyle(
            fontSize: 14,
            fontWeight: choisi ? FontWeight.w700 : FontWeight.w600,
            color: choisi ? Colors.white : Couleurs.nuit,
          ),
        ),
      ),
    ),
  );
}
