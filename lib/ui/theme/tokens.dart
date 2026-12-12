import 'package:material_ui/material_ui.dart';

/// The edo look, same tokens as the other edo apps (gardening hub): apricot gradient,
/// sand background, white tiles with a warm border. Fonts: Poppins 700/800 (headings)
/// and Inter variable (text), bundled in assets/fonts (SIL OFL 1.1).
abstract final class EdoColors {
  static const orange = Color(0xFFF26B21);
  static const gradient = [Color(0xFFFFB347), Color(0xFFFF7A2F), Color(0xFFE8452C)];
  static const sand = Color(0xFFFFF7EF);
  static const peach = Color(0xFFFFE0BD);
  static const text = Color(0xFF1E1A17);
  static const textMuted = Color(0xFF6B5F55);
  static const green = Color(0xFF5B9A2E);
  static const greenText = Color(0xFF3F6E1C); // green text on light background
  static const orangeText = Color(0xFFB84A0E); // orange text on light background
  static const red = Color(0xFFE8452C);
  static const card = Color(0xFFFFFFFF);
  static const cardBorder = Color(0xFFF0DFCF);
  static const danger = Color(0xFFB3261E);
}

abstract final class EdoSizes {
  static const radiusCard = 20.0;
  static const radiusChip = 16.0;
  static const minTouch = 44.0; // touch targets >= 44 px
  static const gap = 12.0;
  static const pagePad = 16.0;
  static const pageMax = 900.0; // lists do not grow wider than this
}

ThemeData edoTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: EdoColors.orange,
    primary: EdoColors.orange,
    surface: EdoColors.sand,
    onSurface: EdoColors.text,
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: EdoColors.sand,
    fontFamily: 'Inter',
    textTheme: const TextTheme(
      headlineMedium: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w800),
      headlineSmall: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w800),
      titleLarge: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700),
      titleMedium: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700),
    ).apply(bodyColor: EdoColors.text, displayColor: EdoColors.text),
    cardTheme: const CardThemeData(
      color: EdoColors.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(EdoSizes.radiusCard)),
        side: BorderSide(color: EdoColors.cardBorder),
      ),
    ),
    materialTapTargetSize: MaterialTapTargetSize.padded,
    visualDensity: VisualDensity.standard,
  );
}

/// 54.3 → "54,3".
String formatDecimal(double value, [int digits = 1]) =>
    value.toStringAsFixed(digits).replaceAll('.', ',');
