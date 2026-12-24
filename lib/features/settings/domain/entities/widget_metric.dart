/// What the floating widget's compact bar reports.
enum WidgetMetric {
  cpu,
  memory,
  both;

  static WidgetMetric fromName(String? name) {
    for (final WidgetMetric metric in WidgetMetric.values) {
      if (metric.name == name) return metric;
    }
    return WidgetMetric.both;
  }
}
