import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// Identité « Couleurs du Togo ».
abstract final class Couleurs {
  static const vert = Color(0xFF007A3D);
  static const jaune = Color(0xFFFFCE00);
  static const rouge = Color(0xFFD21034);
  static const nuit = Color(0xFF0B1A12);
  static const menthe = Color(0xFFEEF6F1);
  static const gris = Color(0xFF5C6B63);
}

TextStyle titre(double taille, {Color couleur = Couleurs.nuit}) =>
    GoogleFonts.bricolageGrotesque(
      fontSize: taille,
      fontWeight: FontWeight.w800,
      color: couleur,
      letterSpacing: -1,
      height: 1,
    );

ThemeData construireTheme() => ThemeData(
  useMaterial3: true,
  scaffoldBackgroundColor: Colors.white,
  colorScheme: ColorScheme.fromSeed(
    seedColor: Couleurs.vert,
    primary: Couleurs.vert,
    error: Couleurs.rouge,
  ),
  textTheme: GoogleFonts.interTextTheme().apply(
    bodyColor: Couleurs.nuit,
    displayColor: Couleurs.nuit,
  ),
);
