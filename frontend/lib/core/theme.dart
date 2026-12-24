import 'package:flutter/material.dart';

/// SinalPlay — Streaming Cinema design tokens.
class AppTheme {
  static const primary = Color(0xFFFFFFFF);
  static const onPrimary = Color(0xFF0F1014);
  static const primaryContainer = Color(0xFFE5E7EB);
  static const secondary = Color(0xFF38BDF8);
  static const secondaryContainer = Color(0xFF0284C7);
  static const live = Color(0xFFE50914);
  static const success = Color(0xFF34D399);

  static const bg = Color(0xFF0F1014);
  static const surface = Color(0xFF181A22);
  static const surfaceLowest = Color(0xFF0A0B0E);
  static const surfaceLow = Color(0xFF14161D);
  static const surfaceHigh = Color(0xFF222530);
  static const surfaceHighest = Color(0xFF2C303D);

  static const text = Color(0xFFF3F4F6);
  static const muted = Color(0xFFA1A7B3);
  static const outline = Color(0xFF7A8291);
  static const outlineVariant = Color(0xFF2A2E39);

  // Legacy aliases used across screens.
  static const accent = primary;
  static const contentPanel = bg;
  static const previewPanel = surface;
  static const favorite = live;
  static const cyan = secondary;

  // Shapes
  static const radiusSm = 4.0;
  static const radiusDefault = 6.0;
  static const radiusMd = 8.0;
  static const radiusLg = 12.0;

  static ThemeData dark() {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bg,
      canvasColor: bg,
      colorScheme: const ColorScheme.dark(
        primary: primary,
        onPrimary: onPrimary,
        primaryContainer: primaryContainer,
        onPrimaryContainer: onPrimary,
        secondary: secondary,
        onSecondary: Color(0xFF002B3D),
        secondaryContainer: secondaryContainer,
        surface: surface,
        onSurface: text,
        error: Color(0xFFFCA5A5),
        outline: outline,
        outlineVariant: outlineVariant,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: TextStyle(color: text, fontSize: 22, fontWeight: FontWeight.w600),
      ),
      textTheme: const TextTheme(
        headlineLarge: TextStyle(color: text, fontWeight: FontWeight.w700, fontSize: 44, height: 1.14, letterSpacing: -0.5),
        headlineMedium: TextStyle(color: text, fontWeight: FontWeight.w600, fontSize: 24, height: 1.25),
        headlineSmall: TextStyle(color: text, fontWeight: FontWeight.w600, fontSize: 20, height: 1.3),
        titleLarge: TextStyle(color: text, fontWeight: FontWeight.w600, fontSize: 18, height: 1.33),
        titleMedium: TextStyle(color: text, fontWeight: FontWeight.w500, fontSize: 16, height: 1.38),
        bodyLarge: TextStyle(color: text, fontWeight: FontWeight.w400, fontSize: 16, height: 1.5),
        bodyMedium: TextStyle(color: muted, fontWeight: FontWeight.w400, fontSize: 14, height: 1.43),
        bodySmall: TextStyle(color: muted, fontWeight: FontWeight.w400, fontSize: 12, height: 1.33),
        labelLarge: TextStyle(color: text, fontWeight: FontWeight.w600, fontSize: 14, height: 1.43),
        labelMedium: TextStyle(color: text, fontWeight: FontWeight.w500, fontSize: 12, height: 1.33),
        labelSmall: TextStyle(color: text, fontWeight: FontWeight.w500, fontSize: 12, height: 1.17, letterSpacing: 0.3),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceHigh,
        hintStyle: const TextStyle(color: muted, fontSize: 14),
        prefixIconColor: muted,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusDefault),
          borderSide: const BorderSide(color: outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusDefault),
          borderSide: const BorderSide(color: outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusDefault),
          borderSide: const BorderSide(color: primary, width: 2),
        ),
      ),
      focusColor: primary,
      highlightColor: primary.withValues(alpha: 0.12),
      splashColor: Colors.transparent,
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: primary),
      dividerColor: outlineVariant,
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: surfaceHigh,
          borderRadius: BorderRadius.circular(radiusSm),
          border: Border.all(color: outlineVariant),
        ),
        textStyle: const TextStyle(color: text, fontSize: 12),
      ),
    );
  }
}
