import 'dart:async';

import '../../features/settings/domain/entities/widget_metric.dart';
import '../../features/settings/presentation/cubit/settings_cubit.dart';
import '../../features/settings/presentation/cubit/settings_state.dart';
import '../windows/overlay_surface_port.dart';

/// Keeps the floating widget's "what does it show" in step with the setting:
/// once at startup, and again every time the setting changes, live.
class WidgetMetricSync {
  WidgetMetricSync({required SettingsCubit settings, required this.port})
      : _settings = settings;

  final SettingsCubit _settings;
  final OverlaySurfacePort port;

  StreamSubscription<SettingsState>? _subscription;

  /// Pushes the stored value now (so the next launch starts correct) and
  /// watches for changes.
  void start() {
    port.showWidgetMetric(_settings.state.monitoring.widgetMetric);
    _subscription = _settings.stream.listen((SettingsState state) {
      final WidgetMetric metric = state.monitoring.widgetMetric;
      if (metric == _lastPushed) return;
      _lastPushed = metric;
      port.showWidgetMetric(metric);
    });
  }

  WidgetMetric? _lastPushed;

  Future<void> dispose() async {
    await _subscription?.cancel();
    _subscription = null;
  }
}
