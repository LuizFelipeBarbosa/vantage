import 'package:flutter/material.dart';

import 'vantage_tokens.dart';

ThemeData buildVantageTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  final textTheme = base.textTheme.apply(
    bodyColor: VColors.text,
    displayColor: VColors.text,
  );

  return base.copyWith(
    scaffoldBackgroundColor: VColors.ink,
    colorScheme: const ColorScheme.dark(
      surface: VColors.ink,
      primary: VColors.iris,
      secondary: VColors.rise,
      tertiary: VColors.fall,
      outline: VColors.graticule,
    ),
    textTheme: textTheme.copyWith(
      headlineLarge: vUi(32, w: FontWeight.w600),
      headlineMedium: vUi(24, w: FontWeight.w600),
      titleLarge: vUi(20, w: FontWeight.w600),
      titleMedium: vUi(16, w: FontWeight.w600),
      bodyLarge: vUi(16),
      bodyMedium: vUi(14, c: VColors.textDim),
      labelLarge: vUi(14, w: FontWeight.w600),
    ),
    cardTheme: CardThemeData(
      color: VColors.panel,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(VRadius.card),
        side: const BorderSide(color: VColors.graticule),
      ),
      margin: EdgeInsets.zero,
    ),
    dividerTheme: const DividerThemeData(color: VColors.graticule),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: VColors.panel2,
      selectedColor: VColors.iris.withValues(alpha: 0.22),
      side: const BorderSide(color: VColors.graticule),
      shape: const StadiumBorder(),
      labelStyle: vMono(12, c: VColors.text),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: VColors.panel2,
      hintStyle: vUi(14, c: VColors.textFaint),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(VRadius.ctrl),
        borderSide: const BorderSide(color: VColors.graticule),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(VRadius.ctrl),
        borderSide: const BorderSide(color: VColors.graticule),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(VRadius.ctrl),
        borderSide: const BorderSide(color: VColors.iris),
      ),
    ),
  );
}
