/// Where the floating widget sits in the Windows Z-order.
enum WidgetLayerMode {
  /// Above every other window, kept there. What the widget has always done.
  alwaysOnTop,

  /// On the desktop only: any normal window covers it.
  desktopOnly;

  /// Reads a stored name. Anything unrecognised keeps the widget on top,
  /// which is the behaviour a launch that never chose had.
  static WidgetLayerMode fromName(String? name) {
    for (final WidgetLayerMode mode in WidgetLayerMode.values) {
      if (mode.name == name) return mode;
    }
    return WidgetLayerMode.alwaysOnTop;
  }
}
