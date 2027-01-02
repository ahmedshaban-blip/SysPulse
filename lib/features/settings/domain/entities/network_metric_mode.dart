/// Which direction the speed readouts show. Same shape as [WidgetMetric]: the
/// setting decides what every surface draws, and the order is what the native
/// widget is told.
enum NetworkMetricMode {
  downloadOnly,
  uploadOnly,
  both;

  static NetworkMetricMode fromName(String? name) {
    for (final NetworkMetricMode mode in NetworkMetricMode.values) {
      if (mode.name == name) return mode;
    }
    return NetworkMetricMode.both;
  }

  bool get showsDownload => this != NetworkMetricMode.uploadOnly;

  bool get showsUpload => this != NetworkMetricMode.downloadOnly;
}
