import 'package:flutter/material.dart';

/// Fresh greens, based on the Forest + sage palette of the mockups, plus a few
/// playful colours for habits, charts and confetti.
class AppColors {
  AppColors._();

  static const primary = Color(0xFF0E7C5E); // primary buttons, selection
  static const logo = Color(0xFF2C6658); // letters and ring of the logo
  static const logoTick = Color(0xFFE5A93C); // tick in the logo
  static const logoTrack = Color(0xFFCFE2D2); // unfilled part of the logo ring
  static const secondary = Color(0xFFE6F5EE); // secondary buttons, highlights
  static const background = Color(0xFFF6FAF8); // screen background
  static const card = Color(0xFFFFFFFF); // form cards
  static const input = Color(0xFFF5FBF8); // input fields
  static const sage = Color(0xFFCDF0DF); // soft info cards
  static const textPrimary = Color(0xFF12312A);
  static const textSecondary = Color(0xFF46605A);
  static const border = Color(0xFFDCEAE3);
  static const error = Color(0xFFB3261E);

  static const emerald = Color(0xFF12A97C);
  static const lime = Color(0xFFC5F04A);

  static const colorPairs = [
    ColorPair(fill: lime, ink: Color(0xFF4F7A00)),
    ColorPair(fill: Color(0xFFFFCFAE), ink: Color(0xFFBF4E10)), // peach
    ColorPair(fill: Color(0xFFFFC6DF), ink: Color(0xFFC0327A)), // pink
    ColorPair(fill: Color(0xFFADEBCF), ink: primary), // mint
    ColorPair(fill: Color(0xFFBADFFF), ink: Color(0xFF1D6BBB)), // sky
    ColorPair(fill: Color(0xFFD9CFFF), ink: Color(0xFF6747D6)), // lilac
  ];

  static final peach = colorPairs[1];
  static final mint = colorPairs[3];
  static final lilac = colorPairs[5];

  /// Confetti and sparks.
  static const playful = [
    lime,
    Color(0xFFFF9D66),
    Color(0xFFFF8CBF),
    emerald,
    Color(0xFF5DB1FF),
    Color(0xFF9B82FF),
  ];

  /// Behind white text, so both ends are dark enough to read it on.
  static const cardGradient = [Color(0xFF0A5F49), Color(0xFF0D8161)];

  /// A habit keeps its colours: they are chosen from its id.
  static ColorPair forHabit(String id) =>
      colorPairs[id.codeUnits.fold(0, (hash, c) => (hash * 31 + c) & 0xFFFFFF) % colorPairs.length];
}

/// A bright [fill] for areas and a darker [ink] of the same hue for outlines
/// and icons.
class ColorPair {
  const ColorPair({required this.fill, required this.ink});

  final Color fill;
  final Color ink;
}
