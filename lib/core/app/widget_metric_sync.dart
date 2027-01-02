import 'dart:async';

import '../../features/settings/domain/entities/network_metric_mode.dart';
import '../../features/settings/domain/entities/widget_layer_mode.dart';
import '../../features/settings/domain/entities/widget_metric.dart';
import '../../features/settings/presentation/cubit/settings_cubit.dart';
import '../../features/settings/presentation/cubit/settings_state.dart';
import '../windows/overlay_surface_port.dart';

/// Keeps the floating widget's two looks in step with the settings: what it
/// shows, and where it sits in the Z-order. Once at startup, then live.
class WidgetMetricSync {
  WidgetMetricSync({required SettingsCubit settings, required this.port})
      : _settings = settings;

  final SettingsCubit _settings;
  final OverlaySurfacePort port;

  StreamSubscription<SettingsState>? _subscription;

  /// Pushes the stored values now (so the next launch starts correct) and
  /// watches for changes.
  void start() {
    port.showWidgetMetric(_settings.state.monitoring.widgetMetric);
    port.showWidgetLayerMode(_settings.state.monitoring.widgetLayerMode);
    port.showNetworkMetricMode(_settings.state.monitoring.networkMetricMode);
    _subscription = _settings.stream.listen((SettingsState state) {
      final WidgetMetric metric = state.monitoring.widgetMetric;
      if (metric != _lastMetric) {
        _lastMetric = metric;
        port.showWidgetMetric(metric);
      }
      final WidgetLayerMode layer = state.monitoring.widgetLayerMode;
      if (layer != _lastLayer) {
        _lastLayer = layer;
        port.showWidgetLayerMode(layer);
      }
      final NetworkMetricMode network = state.monitoring.networkMetricMode;
      if (network != _lastNetwork) {
        _lastNetwork = network;
        port.showNetworkMetricMode(network);
      }
    });
  }

  WidgetMetric? _lastMetric;
  WidgetLayerMode? _lastLayer;
  NetworkMetricMode? _lastNetwork;

  Future<void> dispose() async {
    await _subscription?.cancel();
    _subscription = null;
  }
}
