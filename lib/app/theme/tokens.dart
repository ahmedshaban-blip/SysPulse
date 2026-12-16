// Quvlox Core Telemetry (Palette 01).
//
// This is the only file in the project allowed to contain raw colour values.
// Everything else asks for a semantic token through QuvloxScope.of(context).
// test/theme_guard_test.dart enforces that.
import 'package:material_ui/material_ui.dart';

@immutable
class QuvloxColors {
  const QuvloxColors({
    required this.brightness,
    required this.background,
    required this.surface,
    required this.surfaceSubtle,
    required this.surfaceElevated,
    required this.primary,
    required this.onPrimary,
    required this.accent,
    required this.onAccent,
    required this.textPrimary,
    required this.textSecondary,
    required this.borderSubtle,
    required this.success,
    required this.successSubtle,
    required this.warning,
    required this.warningSubtle,
    required this.info,
    required this.infoSubtle,
    required this.disabledBg,
    required this.disabledText,
    required this.chart1,
    required this.chart3,
    required this.chart4,
    required this.brandStart,
    required this.brandEnd,
  });

  final Brightness brightness;

  /// 60% of the surface: the app canvas.
  final Color background;

  /// 30% of the surface: module containers, nested rows, inputs.
  final Color surface;
  final Color surfaceSubtle;
  final Color surfaceElevated;

  /// 7%: telemetry and RAM clean actions.
  final Color primary;
  final Color onPrimary;

  /// 3%: freeze, kill process tree, critical alerts. Nothing else.
  final Color accent;
  final Color onAccent;

  final Color textPrimary;
  final Color textSecondary;
  final Color borderSubtle;

  final Color success;
  final Color successSubtle;
  final Color warning;
  final Color warningSubtle;
  final Color info;
  final Color infoSubtle;

  final Color disabledBg;
  final Color disabledText;

  final Color chart1;
  final Color chart3;
  final Color chart4;

  /// The brand gradient may only be used on the health hero card and on chart
  /// area fills.
  final Color brandStart;
  final Color brandEnd;

  LinearGradient get brandGradient => LinearGradient(
        begin: const Alignment(-0.7, -0.7),
        end: const Alignment(0.7, 0.7),
        colors: <Color>[brandStart, brandEnd],
      );

  bool get isDark => brightness == Brightness.dark;
}

const QuvloxColors quvloxDark = QuvloxColors(
  brightness: Brightness.dark,
  background: Color(0xFF081217),
  surface: Color(0xFF0F1E26),
  surfaceSubtle: Color(0xFF142630),
  surfaceElevated: Color(0xFF1A313D),
  primary: Color(0xFF16A37F),
  onPrimary: Color(0xFF081217),
  accent: Color(0xFFF07156),
  onAccent: Color(0xFF081217),
  textPrimary: Color(0xFFF1F5F9),
  textSecondary: Color(0xFF94A3B8),
  borderSubtle: Color(0xFF1E3540),
  success: Color(0xFF22C55E),
  successSubtle: Color(0xFF143326),
  warning: Color(0xFFF59E0B),
  warningSubtle: Color(0xFF332512),
  info: Color(0xFF38BDF8),
  infoSubtle: Color(0xFF122B3B),
  disabledBg: Color(0xFF16252D),
  disabledText: Color(0xFF475569),
  chart1: Color(0xFF16A37F),
  chart3: Color(0xFFFBBF24),
  chart4: Color(0xFF60A5FA),
  brandStart: Color(0xFF0F4C5C),
  brandEnd: Color(0xFF16A37F),
);

const QuvloxColors quvloxLight = QuvloxColors(
  brightness: Brightness.light,
  background: Color(0xFFF8FAFC),
  surface: Color(0xFFE6F4F1),
  surfaceSubtle: Color(0xFFFFFFFF),
  surfaceElevated: Color(0xFFFFFFFF),
  primary: Color(0xFF0F4C5C),
  onPrimary: Color(0xFFFFFFFF),
  accent: Color(0xFFE85D3F),
  onAccent: Color(0xFFFFFFFF),
  textPrimary: Color(0xFF0F172A),
  textSecondary: Color(0xFF475569),
  borderSubtle: Color(0xFFD1E5E0),
  success: Color(0xFF15803D),
  successSubtle: Color(0xFFDCFCE7),
  warning: Color(0xFFB45309),
  warningSubtle: Color(0xFFFEF3C7),
  info: Color(0xFF0F4C5C),
  infoSubtle: Color(0xFFE0F2FE),
  disabledBg: Color(0xFFE2E8F0),
  disabledText: Color(0xFF94A3B8),
  chart1: Color(0xFF0F4C5C),
  chart3: Color(0xFFD97706),
  chart4: Color(0xFF2563EB),
  brandStart: Color(0xFF0F4C5C),
  brandEnd: Color(0xFF16A37F),
);

/// Type families. The first name resolves once the TTFs are in assets/fonts;
/// until then Windows falls back to the second.
class QuvloxType {
  static const String display = 'Space Grotesk';
  static const String ui = 'Plus Jakarta Sans';
  static const String mono = 'JetBrains Mono';

  static const List<String> displayFallback = <String>['Segoe UI Variable Display', 'Segoe UI'];
  static const List<String> uiFallback = <String>['Segoe UI Variable Text', 'Segoe UI'];
  static const List<String> monoFallback = <String>['Cascadia Mono', 'Consolas'];
}
