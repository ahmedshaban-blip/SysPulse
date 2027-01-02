import 'package:equatable/equatable.dart';

import 'network_metric_mode.dart';
import 'widget_layer_mode.dart';
import 'widget_metric.dart';

class MonitoringSettings extends Equatable {
  const MonitoringSettings({
    this.refreshSeconds = 2,
    this.widgetMetric = WidgetMetric.both,
    this.networkMetricMode = NetworkMetricMode.both,
    this.showCompactNetworkSpeed = true,
    this.showExpandedNetworkSpeed = true,
    this.widgetLayerMode = WidgetLayerMode.alwaysOnTop,
    this.heavyCpuPercent = 25,
    this.heavyMemoryMb = 750,
  });

  final int refreshSeconds;
  final WidgetMetric widgetMetric;

  /// Which direction the speed readouts show.
  final NetworkMetricMode networkMetricMode;

  /// Whether the compact square draws its speed line. Its own switch, so the
  /// square can carry the rates without the panel's choice affecting it.
  final bool showCompactNetworkSpeed;

  /// Whether the open widget and the panel draw the speed line.
  final bool showExpandedNetworkSpeed;

  /// Where the floating widget sits relative to other windows.
  final WidgetLayerMode widgetLayerMode;
  final int heavyCpuPercent;
  final int heavyMemoryMb;

  MonitoringSettings copyWith({
    int? refreshSeconds,
    WidgetMetric? widgetMetric,
    NetworkMetricMode? networkMetricMode,
    bool? showCompactNetworkSpeed,
    bool? showExpandedNetworkSpeed,
    WidgetLayerMode? widgetLayerMode,
    int? heavyCpuPercent,
    int? heavyMemoryMb,
  }) {
    return MonitoringSettings(
      refreshSeconds: refreshSeconds ?? this.refreshSeconds,
      widgetMetric: widgetMetric ?? this.widgetMetric,
      networkMetricMode: networkMetricMode ?? this.networkMetricMode,
      showCompactNetworkSpeed:
          showCompactNetworkSpeed ?? this.showCompactNetworkSpeed,
      showExpandedNetworkSpeed:
          showExpandedNetworkSpeed ?? this.showExpandedNetworkSpeed,
      widgetLayerMode: widgetLayerMode ?? this.widgetLayerMode,
      heavyCpuPercent: heavyCpuPercent ?? this.heavyCpuPercent,
      heavyMemoryMb: heavyMemoryMb ?? this.heavyMemoryMb,
    );
  }

  @override
  List<Object?> get props =>
      <Object?>[
        refreshSeconds,
        widgetMetric,
        networkMetricMode,
        showCompactNetworkSpeed,
        showExpandedNetworkSpeed,
        widgetLayerMode,
        heavyCpuPercent,
        heavyMemoryMb,
      ];
}
