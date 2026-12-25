import 'package:flutter/material.dart';

/// An arrow that points the way the language reads.
///
/// A left-pointing arrow means "back" only in a left-to-right language. In
/// Arabic the same control has to point right, and a version separator or a
/// quiet-hours range has to read in the other direction too. One widget, so
/// every arrow in the app mirrors the same way.
class DirectionalArrow extends StatelessWidget {
  const DirectionalArrow({
    super.key,
    required this.color,
    this.size = 14,
    this.pointsForward = true,
  });

  final Color color;
  final double size;

  /// True for an arrow that leads on (a "to" arrow, a "next" arrow); false for
  /// one that leads back.
  final bool pointsForward;

  @override
  Widget build(BuildContext context) {
    final bool isRtl = Directionality.of(context) == TextDirection.rtl;
    // Forward is the arrow pointing the way the text runs; back is the other.
    final bool useForwardIcon = pointsForward != isRtl;
    return Icon(
      useForwardIcon ? Icons.arrow_forward : Icons.arrow_back,
      size: size,
      color: color,
    );
  }
}
