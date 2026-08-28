import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Design tokens for SHEELD's two-colour (white + pink) UI.
/// Every screen should pull colors/type from here rather than
/// hardcoding hex values, so the palette stays a single source of truth.
class AppColors {
  AppColors._();

  static const cream = Color(0xFFFFF5FA);
  static const card = Colors.white;

  static const pink = Color(0xFFFF2E93);
  static const pinkLight = Color(0xFFFF7DC0);
  static const pinkDeep = Color(0xFFC21470);
  static const pinkPale = Color(0xFFFFE3F1);

  static const ink = Color(0xFF1A1420);
  static final inkSoft = ink.withOpacity(0.62);
  static final inkFaint = ink.withOpacity(0.36);
  static final line = ink.withOpacity(0.09);
  static final lineStrong = ink.withOpacity(0.16);

  // The one deliberate neutral: "offline" reads as brand-less, not just another shade of pink.
  static const offline = Color(0xFF948D9F);
  static final offlineTile = ink.withOpacity(0.06);

  static const headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [pink, pinkDeep],
  );
}

class AppText {
  AppText._();

  static TextStyle display({double size = 23, FontWeight weight = FontWeight.w700, Color? color}) =>
      GoogleFonts.fraunces(fontSize: size, fontWeight: weight, color: color ?? AppColors.ink, height: 1.18);

  static TextStyle body({double size = 12.5, FontWeight weight = FontWeight.w400, Color? color}) =>
      GoogleFonts.sora(fontSize: size, fontWeight: weight, color: color ?? AppColors.inkSoft, height: 1.5);

  static TextStyle label({double size = 10, FontWeight weight = FontWeight.w700, Color? color, double spacing = 1.4}) =>
      GoogleFonts.sora(fontSize: size, fontWeight: weight, color: color ?? AppColors.inkFaint, letterSpacing: spacing);

  static TextStyle mono({double size = 14, FontWeight weight = FontWeight.w500, Color? color}) =>
      GoogleFonts.jetBrainsMono(
        fontSize: size,
        fontWeight: weight,
        color: color ?? AppColors.ink,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}
