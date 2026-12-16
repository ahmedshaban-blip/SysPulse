import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'quvlox_tokens.dart';

/// Typography & Theme builders enforcing `@quvlox_studio` standards:
/// - Display Headings: `Space Grotesk`
/// - UI Body Copy: `Plus Jakarta Sans` (with `Cairo` fallback for Arabic RTL)
/// - Metrics / PIDs / Counters: `JetBrains Mono`
class AppTheme {
  const AppTheme._();

  static ThemeData get light => _buildTheme(
        brightness: Brightness.light,
        tokens: QuvloxTokens.light,
      );

  static ThemeData get dark => _buildTheme(
        brightness: Brightness.dark,
        tokens: QuvloxTokens.dark,
      );

  static TextStyle mono(
    BuildContext context, {
    double fontSize = 12,
    FontWeight fontWeight = FontWeight.w500,
    Color? color,
  }) {
    final tokens = context.quvlox;
    return GoogleFonts.jetBrainsMono(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? tokens.textPrimary,
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    );
  }

  static TextStyle display(
    BuildContext context, {
    double fontSize = 20,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
    double? letterSpacing,
  }) {
    final tokens = context.quvlox;
    return GoogleFonts.spaceGrotesk(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? tokens.textPrimary,
      letterSpacing: letterSpacing ?? -0.3,
    );
  }

  static ThemeData _buildTheme({
    required Brightness brightness,
    required QuvloxTokens tokens,
  }) {
    final baseTextTheme = GoogleFonts.plusJakartaSansTextTheme().apply(
      bodyColor: tokens.textPrimary,
      displayColor: tokens.textPrimary,
      fontFamilyFallback: const <String>['Cairo', 'Segoe UI'],
    );

    final displayStyle = GoogleFonts.spaceGrotesk(
      color: tokens.textPrimary,
      fontWeight: FontWeight.w700,
    );

    final textTheme = baseTextTheme.copyWith(
      displayLarge: displayStyle.copyWith(fontSize: 32, letterSpacing: -0.6),
      displayMedium: displayStyle.copyWith(fontSize: 26, letterSpacing: -0.5),
      displaySmall: displayStyle.copyWith(fontSize: 22, letterSpacing: -0.4),
      headlineMedium: displayStyle.copyWith(fontSize: 18, letterSpacing: -0.3),
      headlineSmall: displayStyle.copyWith(fontSize: 16, letterSpacing: -0.2),
      titleMedium: baseTextTheme.titleMedium?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: tokens.textPrimary,
      ),
      bodyMedium: baseTextTheme.bodyMedium?.copyWith(
        fontSize: 13,
        color: tokens.textPrimary,
      ),
      bodySmall: baseTextTheme.bodySmall?.copyWith(
        fontSize: 12,
        color: tokens.textSecondary,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: tokens.background,
      canvasColor: tokens.background,
      dividerColor: tokens.borderSubtle,
      focusColor: tokens.focusRing,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: tokens.primary,
        onPrimary: tokens.onPrimary,
        secondary: tokens.accent,
        onSecondary: tokens.onAccent,
        error: tokens.error,
        onError: tokens.onAccent,
        surface: tokens.surface,
        onSurface: tokens.textPrimary,
        outline: tokens.borderSubtle,
      ),
      textTheme: textTheme,
      cardTheme: CardThemeData(
        color: tokens.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: tokens.borderSubtle, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.surfaceElevated,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: tokens.borderSubtle, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.surfaceSubtle,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        hintStyle: TextStyle(color: tokens.textSecondary, fontSize: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: tokens.borderSubtle, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: tokens.borderSubtle, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: tokens.focusRing, width: 1.5),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: tokens.surfaceElevated,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: tokens.borderSubtle, width: 1),
        ),
        textStyle: TextStyle(color: tokens.textPrimary, fontSize: 11),
      ),
      extensions: <ThemeExtension<dynamic>>[tokens],
    );
  }
}
