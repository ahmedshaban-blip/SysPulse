import '../../features/settings/domain/entities/network_metric_mode.dart';
import '../../features/settings/domain/entities/widget_layer_mode.dart';
import '../../features/settings/domain/entities/widget_metric.dart';
import 'native_windows_surfaces_bridge.dart';

/// The two things the app needs from the native overlay: which metrics the
/// compact widget draws, and where it sits in the Z-order. Behind a port so the
/// pushes can be tested without a window.
abstract class OverlaySurfacePort {
  void showWidgetMetric(WidgetMetric metric);

  void showWidgetLayerMode(WidgetLayerMode mode);

  void showNetworkMetricMode(NetworkMetricMode mode);

  /// Whether the speed line is drawn while the widget is compact, and while it
  /// is open. Two switches, so they travel together.
  void showNetworkSpeedVisibility({
    required bool compact,
    required bool expanded,
  });
}

/// The real overlay, through the existing mailbox window messages.
class NativeOverlaySurfacePort implements OverlaySurfacePort {
  NativeOverlaySurfacePort({NativeWindowsSurfacesBridge? bridge})
      : _bridge = bridge ?? NativeWindowsSurfacesBridge();

  final NativeWindowsSurfacesBridge _bridge;

  @override
  void showWidgetMetric(WidgetMetric metric) =>
      _bridge.setWidgetMetric(metric.index);

  @override
  void showWidgetLayerMode(WidgetLayerMode mode) =>
      _bridge.setWidgetLayerMode(mode.index);

  @override
  void showNetworkMetricMode(NetworkMetricMode mode) =>
      _bridge.setNetworkMetricMode(mode.index);

  @override
  void showNetworkSpeedVisibility({
    required bool compact,
    required bool expanded,
  }) =>
      _bridge.setNetworkSpeedVisibility(compact: compact, expanded: expanded);
}
