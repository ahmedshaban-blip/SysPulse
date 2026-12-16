import 'package:flutter/material.dart';

/// Quvlox Studio (@quvlox_studio) — Quvlox Core Telemetry (Palette 01)
///
/// Strict UI & Color System Guardrails:
/// - 60% Base Canvas: [background]
/// - 30% Modular Cards & Containers: [surface], [surfaceSubtle], [surfaceElevated]
/// - 7% Primary Telemetry & RAM Clean Actions: [primary] / [onPrimary]
/// - 3% Freeze / Kill Process Tree CTAs & Critical Alerts: [accent] / [onAccent]
/// - No raw hex values in widgets; always read via `context.quvlox`.
/// - [heroAndChartGradient] is restricted strictly to the Hero System Health
///   summary card and telemetry chart area fills.
@immutable
class QuvloxTokens extends ThemeExtension<QuvloxTokens> {
  const QuvloxTokens({
    required this.background,
    required this.surface,
    required this.surfaceSubtle,
    required this.surfaceElevated,
    required this.scrim,
    required this.primary,
    required this.primaryHover,
    required this.onPrimary,
    required this.accent,
    required this.accentHover,
    required this.onAccent,
    required this.textPrimary,
    required this.textSecondary,
    required this.borderSubtle,
    required this.success,
    required this.successSubtle,
    required this.warning,
    required this.warningSubtle,
    required this.error,
    required this.errorSubtle,
    required this.info,
    required this.infoSubtle,
    required this.disabledBg,
    required this.disabledText,
    required this.focusRing,
    required this.chart1,
    required this.chart2,
    required this.chart3,
    required this.chart4,
    required this.chart5,
  });

  final Color background;
  final Color surface;
  final Color surfaceSubtle;
  final Color surfaceElevated;
  final Color scrim;
  final Color primary;
  final Color primaryHover;
  final Color onPrimary;
  final Color accent;
  final Color accentHover;
  final Color onAccent;
  final Color textPrimary;
  final Color textSecondary;
  final Color borderSubtle;
  final Color success;
  final Color successSubtle;
  final Color warning;
  final Color warningSubtle;
  final Color error;
  final Color errorSubtle;
  final Color info;
  final Color infoSubtle;
  final Color disabledBg;
  final Color disabledText;
  final Color focusRing;
  final Color chart1;
  final Color chart2;
  final Color chart3;
  final Color chart4;
  final Color chart5;

  /// Exclusive brand gradient (`linear-gradient(135deg, #0F4C5C 0%, #16A37F 100%)`).
  /// Restricted strictly to the Hero System Health summary card and chart area fills.
  static const LinearGradient heroAndChartGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[
      Color(0xFF0F4C5C),
      Color(0xFF16A37F),
    ],
  );

  /// Light Palette — Quvlox Core Telemetry (Palette 01)
  static const QuvloxTokens light = QuvloxTokens(
    background: Color(0xFFF8FAFC),
    surface: Color(0xFFE6F4F1),
    surfaceSubtle: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFFFFFFF),
    scrim: Color(0x66081217),
    primary: Color(0xFF0F4C5C),
    primaryHover: Color(0xFF0B3945),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFFE85D3F),
    accentHover: Color(0xFFD1492B),
    onAccent: Color(0xFFFFFFFF),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF475569),
    borderSubtle: Color(0xFFD1E5E0),
    success: Color(0xFF15803D),
    successSubtle: Color(0xFFDCFCE7),
    warning: Color(0xFFB45309),
    warningSubtle: Color(0xFFFEF3C7),
    error: Color(0xFFB91C1C),
    errorSubtle: Color(0xFFFEE2E2),
    info: Color(0xFF0F4C5C),
    infoSubtle: Color(0xFFE0F2FE),
    disabledBg: Color(0xFFE2E8F0),
    disabledText: Color(0xFF94A3B8),
    focusRing: Color(0xFF16A37F),
    chart1: Color(0xFF0F4C5C),
    chart2: Color(0xFFE85D3F),
    chart3: Color(0xFFD97706),
    chart4: Color(0xFF2563EB),
    chart5: Color(0xFF64748B),
  );

  /// Dark Palette — Quvlox Core Telemetry (Palette 01)
  static const QuvloxTokens dark = QuvloxTokens(
    background: Color(0xFF081217),
    surface: Color(0xFF0F1E26),
    surfaceSubtle: Color(0xFF142630),
    surfaceElevated: Color(0xFF1A313D),
    scrim: Color(0xB3020608),
    primary: Color(0xFF16A37F),
    primaryHover: Color(0xFF1ED1A3),
    onPrimary: Color(0xFF081217),
    accent: Color(0xFFF07156),
    accentHover: Color(0xFFFF856B),
    onAccent: Color(0xFF081217),
    textPrimary: Color(0xFFF1F5F9),
    textSecondary: Color(0xFF94A3B8),
    borderSubtle: Color(0xFF1E3540),
    success: Color(0xFF22C55E),
    successSubtle: Color(0xFF143326),
    warning: Color(0xFFF59E0B),
    warningSubtle: Color(0xFF332512),
    error: Color(0xFFEF4444),
    errorSubtle: Color(0xFF36171C),
    info: Color(0xFF38BDF8),
    infoSubtle: Color(0xFF122B3B),
    disabledBg: Color(0xFF16252D),
    disabledText: Color(0xFF475569),
    focusRing: Color(0xFF22D3EE),
    chart1: Color(0xFF16A37F),
    chart2: Color(0xFFF07156),
    chart3: Color(0xFFFBBF24),
    chart4: Color(0xFF60A5FA),
    chart5: Color(0xFF94A3B8),
  );

  @override
  QuvloxTokens copyWith({
    Color? background,
    Color? surface,
    Color? surfaceSubtle,
    Color? surfaceElevated,
    Color? scrim,
    Color? primary,
    Color? primaryHover,
    Color? onPrimary,
    Color? accent,
    Color? accentHover,
    Color? onAccent,
    Color? textPrimary,
    Color? textSecondary,
    Color? borderSubtle,
    Color? success,
    Color? successSubtle,
    Color? warning,
    Color? warningSubtle,
    Color? error,
    Color? errorSubtle,
    Color? info,
    Color? infoSubtle,
    Color? disabledBg,
    Color? disabledText,
    Color? focusRing,
    Color? chart1,
    Color? chart2,
    Color? chart3,
    Color? chart4,
    Color? chart5,
  }) {
    return QuvloxTokens(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      scrim: scrim ?? this.scrim,
      primary: primary ?? this.primary,
      primaryHover: primaryHover ?? this.primaryHover,
      onPrimary: onPrimary ?? this.onPrimary,
      accent: accent ?? this.accent,
      accentHover: accentHover ?? this.accentHover,
      onAccent: onAccent ?? this.onAccent,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      success: success ?? this.success,
      successSubtle: successSubtle ?? this.successSubtle,
      warning: warning ?? this.warning,
      warningSubtle: warningSubtle ?? this.warningSubtle,
      error: error ?? this.error,
      errorSubtle: errorSubtle ?? this.errorSubtle,
      info: info ?? this.info,
      infoSubtle: infoSubtle ?? this.infoSubtle,
      disabledBg: disabledBg ?? this.disabledBg,
      disabledText: disabledText ?? this.disabledText,
      focusRing: focusRing ?? this.focusRing,
      chart1: chart1 ?? this.chart1,
      chart2: chart2 ?? this.chart2,
      chart3: chart3 ?? this.chart3,
      chart4: chart4 ?? this.chart4,
      chart5: chart5 ?? this.chart5,
    );
  }

  @override
  QuvloxTokens lerp(ThemeExtension<QuvloxTokens>? other, double t) {
    if (other is! QuvloxTokens) return this;
    return QuvloxTokens(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      primaryHover: Color.lerp(primaryHover, other.primaryHover, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentHover: Color.lerp(accentHover, other.accentHover, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      success: Color.lerp(success, other.success, t)!,
      successSubtle: Color.lerp(successSubtle, other.successSubtle, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSubtle: Color.lerp(warningSubtle, other.warningSubtle, t)!,
      error: Color.lerp(error, other.error, t)!,
      errorSubtle: Color.lerp(errorSubtle, other.errorSubtle, t)!,
      info: Color.lerp(info, other.info, t)!,
      infoSubtle: Color.lerp(infoSubtle, other.infoSubtle, t)!,
      disabledBg: Color.lerp(disabledBg, other.disabledBg, t)!,
      disabledText: Color.lerp(disabledText, other.disabledText, t)!,
      focusRing: Color.lerp(focusRing, other.focusRing, t)!,
      chart1: Color.lerp(chart1, other.chart1, t)!,
      chart2: Color.lerp(chart2, other.chart2, t)!,
      chart3: Color.lerp(chart3, other.chart3, t)!,
      chart4: Color.lerp(chart4, other.chart4, t)!,
      chart5: Color.lerp(chart5, other.chart5, t)!,
    );
  }
}

extension QuvloxTokensContext on BuildContext {
  QuvloxTokens get quvlox =>
      Theme.of(this).extension<QuvloxTokens>() ?? QuvloxTokens.dark;
}
