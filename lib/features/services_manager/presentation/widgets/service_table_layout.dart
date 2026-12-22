import 'package:flutter/widgets.dart';

/// Column widths shared by the header and every row, so the table never drifts
/// out of alignment.
class ServiceTableLayout {
  const ServiceTableLayout._();

  static const double status = 104;
  static const double startup = 138;
  static const double logon = 126;
  static const double pid = 58;
  static const double actions = 176;
  static const double gap = 10;
  static const double rowHeight = 50;
  static const double headerHeight = 26;
  static const double groupHeight = 28;

  static const EdgeInsets horizontalPadding =
      EdgeInsets.symmetric(horizontal: 8);
}
