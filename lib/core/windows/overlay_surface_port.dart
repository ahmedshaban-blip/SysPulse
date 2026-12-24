import '../../features/settings/domain/entities/widget_metric.dart';
import 'native_windows_surfaces_bridge.dart';

/// The one thing the app needs from the native overlay: which metrics the
/// compact widget draws. Behind a port so the push can be tested without a
/// window.
abstract class OverlaySurfacePort {
  void showWidgetMetric(WidgetMetric metric);
}

/// The real overlay, through the existing mailbox window messages.
class NativeOverlaySurfacePort implements OverlaySurfacePort {
  NativeOverlaySurfacePort({NativeWindowsSurfacesBridge? bridge})
      : _bridge = bridge ?? NativeWindowsSurfacesBridge();

  final NativeWindowsSurfacesBridge _bridge;

  @override
  void showWidgetMetric(WidgetMetric metric) =>
      _bridge.setWidgetMetric(metric.index);
}
