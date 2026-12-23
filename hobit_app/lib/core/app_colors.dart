import 'package:flutter/material.dart';

/// Fresh greens, based on the Forest + sage palette of the mockups, plus a few
/// playful colours for habits, charts and confetti.
///
/// These are the light colours and the ones that never change. Widgets take
/// theirs from `context.colors`, which also knows dark mode.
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
}

/// A bright [fill] for areas and a darker [ink] of the same hue for outlines
/// and icons.
class ColorPair {
  const ColorPair({required this.fill, required this.ink});

  final Color fill;
  final Color ink;
}

/// The colours of one look, light or dark.
class HobitColors {
  const HobitColors({
    required this.primary,
    required this.onPrimary,
    required this.logo,
    required this.logoTrack,
    required this.secondary,
    required this.background,
    required this.card,
    required this.sage,
    required this.highlight,
    required this.textPrimary,
    required this.textSecondary,
    required this.border,
    required this.error,
    required this.errorSoft,
    required this.urgent,
    required this.glow,
    required this.pairs,
    required this.bars,
  });

  /// Buttons, selection, titles and icons.
  final Color primary;

  /// Text and icons on [primary], on [error] and on the ink of a pair.
  final Color onPrimary;
  final Color logo;
  final Color logoTrack;

  /// Quiet buttons and the empty part of a chart.
  final Color secondary;
  final Color background;
  final Color card;

  /// Soft info cards.
  final Color sage;

  /// Behind the active tab and half-done days, with [textPrimary] on it.
  final Color highlight;
  final Color textPrimary;
  final Color textSecondary;
  final Color border;
  final Color error;

  /// Background of an error message.
  final Color errorSoft;

  /// High priority.
  final ColorPair urgent;

  /// Warm light behind the last scene of the intro.
  final Color glow;

  /// Colours for habits and cards; [textPrimary] is readable on every fill.
  final List<ColorPair> pairs;

  /// Colours of the bars in a chart.
  final List<Color> bars;

  ColorPair get peach => pairs[1];
  ColorPair get lilac => pairs[5];

  /// A habit keeps its colours: they are chosen from its id.
  ColorPair forHabit(String id) =>
      pairs[id.codeUnits.fold(0, (hash, c) => (hash * 31 + c) & 0xFFFFFF) % pairs.length];

  static final light = HobitColors(
    primary: AppColors.primary,
    onPrimary: Colors.white,
    logo: AppColors.logo,
    logoTrack: AppColors.logoTrack,
    secondary: AppColors.secondary,
    background: AppColors.background,
    card: AppColors.card,
    sage: AppColors.sage,
    highlight: AppColors.lime,
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    border: AppColors.border,
    error: AppColors.error,
    errorSoft: const Color(0xFFFBEAE8),
    urgent: const ColorPair(fill: Color(0xFFFFE8E1), ink: Color(0xFFB93A1D)),
    glow: const Color(0xFFF6E7C4),
    pairs: AppColors.colorPairs,
    bars: [for (final pair in AppColors.colorPairs) pair.fill],
  );

  /// The same hues on a very dark green: deep fills and bright inks.
  static final dark = HobitColors(
    primary: const Color(0xFF62D3AB),
    onPrimary: const Color(0xFF06281E),
    logo: const Color(0xFFBFE8D8),
    logoTrack: const Color(0xFF2F4A41),
    secondary: const Color(0xFF22352E),
    background: const Color(0xFF0E1714),
    card: const Color(0xFF192520),
    sage: const Color(0xFF1B3A2F),
    highlight: const Color(0xFF23604A),
    textPrimary: const Color(0xFFE8F3EE),
    textSecondary: const Color(0xFFA9BDB5),
    border: const Color(0xFF2B3C35),
    error: const Color(0xFFFF8A80),
    errorSoft: const Color(0xFF3B1F1E),
    urgent: const ColorPair(fill: Color(0xFF4A231A), ink: Color(0xFFFFAB95)),
    glow: const Color(0xFF3B3520),
    pairs: _darkPairs,
    bars: [for (final pair in _darkPairs) pair.ink],
  );

  static const _darkPairs = [
    ColorPair(fill: Color(0xFF3A4E0E), ink: AppColors.lime),
    ColorPair(fill: Color(0xFF5A3218), ink: Color(0xFFFFB184)), // peach
    ColorPair(fill: Color(0xFF582641), ink: Color(0xFFFF9CCB)), // pink
    ColorPair(fill: Color(0xFF1A4A39), ink: Color(0xFF6FDDB4)), // mint
    ColorPair(fill: Color(0xFF1D3E5F), ink: Color(0xFF8CC8FF)), // sky
    ColorPair(fill: Color(0xFF3B3166), ink: Color(0xFFC2B4FF)), // lilac
  ];
}

extension ThemeColors on BuildContext {
  HobitColors get colors =>
      Theme.of(this).brightness == Brightness.dark ? HobitColors.dark : HobitColors.light;
}
