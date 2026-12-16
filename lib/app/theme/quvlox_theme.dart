import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

export 'tokens.dart';

/// Hands the active palette to the widget tree.
class QuvloxScope extends InheritedWidget {
  const QuvloxScope({required this.colors, required super.child, super.key});

  final QuvloxColors colors;

  static QuvloxColors of(BuildContext context) {
    final QuvloxScope? scope = context.dependOnInheritedWidgetOfExactType<QuvloxScope>();
    return scope?.colors ?? quvloxDark;
  }

  @override
  bool updateShouldNotify(QuvloxScope oldWidget) => oldWidget.colors != colors;
}

ThemeData buildQuvloxTheme(QuvloxColors c) {
  final ColorScheme base = c.isDark ? const ColorScheme.dark() : const ColorScheme.light();
  return ThemeData(
    brightness: c.brightness,
    colorScheme: base.copyWith(
      primary: c.primary,
      onPrimary: c.onPrimary,
      surface: c.surface,
      onSurface: c.textPrimary,
      error: c.accent,
    ),
    scaffoldBackgroundColor: c.background,
    canvasColor: c.background,
    fontFamily: QuvloxType.ui,
    fontFamilyFallback: QuvloxType.uiFallback,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
  );
}

/// Type scale. Sizes are logical pixels, matching the design surfaces.
class Qt {
  const Qt._();

  static TextStyle micro(QuvloxColors c, {Color? color, double size = 9}) => TextStyle(
        fontFamily: QuvloxType.mono,
        fontFamilyFallback: QuvloxType.monoFallback,
        fontSize: size,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.9,
        color: color ?? c.textSecondary,
      );

  static TextStyle mono(
    QuvloxColors c,
    double size, {
    FontWeight weight = FontWeight.w500,
    Color? color,
  }) =>
      TextStyle(
        fontFamily: QuvloxType.mono,
        fontFamilyFallback: QuvloxType.monoFallback,
        fontSize: size,
        fontWeight: weight,
        letterSpacing: -0.1,
        color: color ?? c.textPrimary,
      );

  static TextStyle ui(
    QuvloxColors c,
    double size, {
    FontWeight weight = FontWeight.w500,
    Color? color,
  }) =>
      TextStyle(
        fontFamily: QuvloxType.ui,
        fontFamilyFallback: QuvloxType.uiFallback,
        fontSize: size,
        fontWeight: weight,
        color: color ?? c.textPrimary,
      );

  static TextStyle display(
    QuvloxColors c,
    double size, {
    FontWeight weight = FontWeight.w600,
    Color? color,
  }) =>
      TextStyle(
        fontFamily: QuvloxType.display,
        fontFamilyFallback: QuvloxType.displayFallback,
        fontSize: size,
        fontWeight: weight,
        letterSpacing: -0.3,
        color: color ?? c.textPrimary,
      );
}

enum Glyph { pulse, minus, square, close, search, lock, chip, shield, disk, power, gear, bolt, chevron, kill }

/// Line glyphs drawn from paths instead of an icon font, so the build carries
/// no font dependency and the stroke weight matches the design at any size.
class QuvloxGlyph extends StatelessWidget {
  const QuvloxGlyph(this.glyph, {required this.color, this.size = 14, super.key});

  final Glyph glyph;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _GlyphPainter(glyph, color)),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.glyph, this.color);

  final Glyph glyph;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final double s = size.width / 16.0;
    canvas.save();
    canvas.scale(s);
    final Paint stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final Paint fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final Path p = Path();

    switch (glyph) {
      case Glyph.pulse:
        p.moveTo(1.2, 9.2);
        p.lineTo(4.4, 9.2);
        p.lineTo(6.0, 3.6);
        p.lineTo(8.8, 12.6);
        p.lineTo(10.6, 9.2);
        p.lineTo(14.8, 9.2);
        canvas.drawPath(p, stroke);
      case Glyph.minus:
        canvas.drawLine(const Offset(4, 8), const Offset(12, 8), stroke);
      case Glyph.square:
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(4, 4, 8, 8), const Radius.circular(1.4)),
          stroke,
        );
      case Glyph.close:
        p.moveTo(5, 5);
        p.lineTo(11, 11);
        p.moveTo(11, 5);
        p.lineTo(5, 11);
        canvas.drawPath(p, stroke);
      case Glyph.search:
        canvas.drawCircle(const Offset(7.2, 7.2), 4.4, stroke);
        canvas.drawLine(const Offset(10.6, 10.6), const Offset(13.6, 13.6), stroke);
      case Glyph.lock:
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(3.5, 7, 9, 6.5), const Radius.circular(1.4)),
          stroke,
        );
        p.moveTo(5.8, 7);
        p.lineTo(5.8, 5.6);
        p.arcToPoint(const Offset(10.2, 5.6), radius: const Radius.circular(2.2), clockwise: true);
        p.lineTo(10.2, 7);
        canvas.drawPath(p, stroke);
      case Glyph.chip:
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(4.5, 4.5, 7, 7), const Radius.circular(1.2)),
          stroke,
        );
        for (final double v in <double>[6.5, 9.5]) {
          canvas.drawLine(Offset(v, 1.8), Offset(v, 4.2), stroke);
          canvas.drawLine(Offset(v, 11.8), Offset(v, 14.2), stroke);
          canvas.drawLine(Offset(1.8, v), Offset(4.2, v), stroke);
          canvas.drawLine(Offset(11.8, v), Offset(14.2, v), stroke);
        }
      case Glyph.shield:
        p.moveTo(8, 2);
        p.lineTo(3, 4);
        p.lineTo(3, 8.2);
        p.quadraticBezierTo(3, 12.4, 8, 14.2);
        p.quadraticBezierTo(13, 12.4, 13, 8.2);
        p.lineTo(13, 4);
        p.close();
        canvas.drawPath(p, stroke);
      case Glyph.disk:
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(2, 3.5, 12, 9), const Radius.circular(1.5)),
          stroke,
        );
        canvas.drawCircle(const Offset(8, 8), 2.1, stroke);
      case Glyph.power:
        canvas.drawLine(const Offset(8, 2.5), const Offset(8, 7.6), stroke);
        p.moveTo(5.2, 4.6);
        p.arcToPoint(const Offset(10.8, 4.6), radius: const Radius.circular(5.4), clockwise: true);
        canvas.drawPath(p, stroke);
      case Glyph.gear:
        canvas.drawCircle(const Offset(8, 8), 2.2, stroke);
        for (int i = 0; i < 8; i++) {
          final double a = i * math.pi / 4;
          final double ca = math.cos(a);
          final double sa = math.sin(a);
          canvas.drawLine(
            Offset(8 + 4.6 * ca, 8 + 4.6 * sa),
            Offset(8 + 6.2 * ca, 8 + 6.2 * sa),
            stroke,
          );
        }
      case Glyph.bolt:
        p.moveTo(9.4, 1.8);
        p.lineTo(5.6, 9);
        p.lineTo(8.8, 9);
        p.lineTo(8.1, 14.2);
        p.lineTo(12.4, 7);
        p.lineTo(9.2, 7);
        p.close();
        canvas.drawPath(p, fill);
      case Glyph.chevron:
        p.moveTo(4.5, 6.5);
        p.lineTo(8, 10);
        p.lineTo(11.5, 6.5);
        canvas.drawPath(p, stroke);
      case Glyph.kill:
        p.moveTo(5.6, 2.5);
        p.lineTo(10.4, 2.5);
        p.lineTo(13.5, 5.6);
        p.lineTo(13.5, 10.4);
        p.lineTo(10.4, 13.5);
        p.lineTo(5.6, 13.5);
        p.lineTo(2.5, 10.4);
        p.lineTo(2.5, 5.6);
        p.close();
        canvas.drawPath(p, stroke);
        p.reset();
        p.moveTo(6, 6);
        p.lineTo(10, 10);
        p.moveTo(10, 6);
        p.lineTo(6, 10);
        canvas.drawPath(p, stroke);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GlyphPainter old) => old.glyph != glyph || old.color != color;
}
