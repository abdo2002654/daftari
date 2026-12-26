import 'package:flutter/material.dart';

import '../presentation/ledger_presentation.dart';

abstract final class AppTheme {
  static const teal = Color.fromARGB(255, 0, 195, 255);
  static const warmWhite = Color(0xFFF8F5EE);
  static const darkSurface = Color(0xFF182326);

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: teal,
      brightness: Brightness.light,
      surface: warmWhite,
    );
    return _theme(scheme);
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: teal,
      brightness: Brightness.dark,
      surface: darkSurface,
    );
    return _theme(scheme);
  }

  static ThemeData _theme(ColorScheme scheme) {
    final baseTextTheme =
        (scheme.brightness == Brightness.dark
                ? Typography.material2021().white
                : Typography.material2021().black)
            .apply(
              fontFamily: 'GoogleSans',
              fontFamilyFallback: const ['Cairo'],
              bodyColor: scheme.onSurface,
              displayColor: scheme.onSurface,
            );
    TextStyle? withArabicLineHeight(TextStyle? style) =>
        style?.copyWith(height: 1.3);
    final textTheme = TextTheme(
      displayLarge: withArabicLineHeight(baseTextTheme.displayLarge),
      displayMedium: withArabicLineHeight(baseTextTheme.displayMedium),
      displaySmall: withArabicLineHeight(baseTextTheme.displaySmall),
      headlineLarge: withArabicLineHeight(baseTextTheme.headlineLarge),
      headlineMedium: withArabicLineHeight(baseTextTheme.headlineMedium),
      headlineSmall: withArabicLineHeight(baseTextTheme.headlineSmall),
      titleLarge: withArabicLineHeight(baseTextTheme.titleLarge),
      titleMedium: withArabicLineHeight(baseTextTheme.titleMedium),
      titleSmall: withArabicLineHeight(baseTextTheme.titleSmall),
      bodyLarge: withArabicLineHeight(baseTextTheme.bodyLarge),
      bodyMedium: withArabicLineHeight(baseTextTheme.bodyMedium),
      bodySmall: withArabicLineHeight(baseTextTheme.bodySmall),
      labelLarge: withArabicLineHeight(baseTextTheme.labelLarge),
      labelMedium: withArabicLineHeight(baseTextTheme.labelMedium),
      labelSmall: withArabicLineHeight(baseTextTheme.labelSmall),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      extensions: <ThemeExtension<dynamic>>[
        LedgerPresentation.defaults(scheme.brightness),
      ],
      fontFamily: 'GoogleSans',
      fontFamilyFallback: const ['Cairo'],
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      scaffoldBackgroundColor: scheme.brightness == Brightness.dark
          ? darkSurface
          : warmWhite,
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
