import 'package:material_ui/material_ui.dart';

/// Central colour palette for Dhaila Mar.
///
/// The game uses a deep-green felt table with restrained gold accents.
abstract final class AppColors {
  // Table and background.
  static const Color background = Color(0xFF06140E);
  static const Color feltDark = Color(0xFF0A2418);
  static const Color felt = Color(0xFF0D3322);
  static const Color feltLight = Color(0xFF154A31);
  static const Color feltHighlight = Color(0xFF1C5C3D);

  // Accents.
  static const Color gold = Color(0xFFD8B45A);
  static const Color goldBright = Color(0xFFF4D98F);
  static const Color goldMuted = Color(0xFF8E7638);

  // Text.
  static const Color cream = Color(0xFFF6F1E3);
  static const Color textMuted = Color(0xFF9DB3A5);
  static const Color textFaint = Color(0xFF688073);

  // Playing cards.
  static const Color cardFace = Color(0xFFFAF8F2);
  static const Color cardEdge = Color(0xFFE4DED0);
  static const Color cardRed = Color(0xFFC23B3B);
  static const Color cardBlack = Color(0xFF1B1F1C);

  // Feedback.
  static const Color success = Color(0xFF5BC08C);
  static const Color danger = Color(0xFFE06A6A);
  static const Color warning = Color(0xFFE8C766);

  // Shadows and dividers.
  static const Color shadow = Color(0x99000000);
  static const Color divider = Color(0x2ED8B45A);
}
