import 'package:flutter/widgets.dart';

/// Column widths shared by the Apps table header and its rows.
class AppsTableLayout {
  const AppsTableLayout._();

  static const double type = 96;
  static const double size = 76;
  static const double installed = 92;
  static const double actions = 150;
  static const double gap = 10;
  static const double rowHeight = 52;
  static const double headerHeight = 26;
  static const double groupHeight = 28;
  static const EdgeInsets horizontalPadding =
      EdgeInsets.symmetric(horizontal: 8);
}
