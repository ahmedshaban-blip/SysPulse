part of 'settings_cubit.dart';

/// The Monitoring section: the refresh cadence, the widget metric and the two
/// thresholds that decide what counts as a heavy app.
extension SettingsCubitMonitoring on SettingsCubit {
  Future<void> setRefreshSeconds(int seconds) => _apply(
        state.snapshot.copyWith(
          monitoring: state.monitoring.copyWith(
            refreshSeconds: SettingsLimits.refresh(seconds),
          ),
        ),
      );

  Future<void> setWidgetMetric(WidgetMetric metric) => _apply(
        state.snapshot.copyWith(
          monitoring: state.monitoring.copyWith(widgetMetric: metric),
        ),
      );

  Future<void> setWidgetLayerMode(WidgetLayerMode mode) => _apply(
        state.snapshot.copyWith(
          monitoring: state.monitoring.copyWith(widgetLayerMode: mode),
        ),
      );

  Future<void> setNetworkMetricMode(NetworkMetricMode mode) => _apply(
        state.snapshot.copyWith(
          monitoring: state.monitoring.copyWith(networkMetricMode: mode),
        ),
      );

  Future<void> setShowCompactNetworkSpeed(bool value) => _apply(
        state.snapshot.copyWith(
          monitoring: state.monitoring.copyWith(showCompactNetworkSpeed: value),
        ),
      );

  Future<void> setShowExpandedNetworkSpeed(bool value) => _apply(
        state.snapshot.copyWith(
          monitoring: state.monitoring.copyWith(showExpandedNetworkSpeed: value),
        ),
      );

  Future<void> setHeavyCpuPercent(int percent) => _apply(
        state.snapshot.copyWith(
          monitoring: state.monitoring.copyWith(
            heavyCpuPercent: SettingsLimits.cpu(percent),
          ),
        ),
      );

  Future<void> setHeavyMemoryMb(int megabytes) => _apply(
        state.snapshot.copyWith(
          monitoring: state.monitoring.copyWith(
            heavyMemoryMb: SettingsLimits.memory(megabytes),
          ),
        ),
      );
}
