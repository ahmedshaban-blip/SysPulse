import 'package:equatable/equatable.dart';

import 'widget_layer_mode.dart';
import 'widget_metric.dart';

class MonitoringSettings extends Equatable {
  const MonitoringSettings({
    this.refreshSeconds = 2,
    this.widgetMetric = WidgetMetric.both,
    this.widgetLayerMode = WidgetLayerMode.alwaysOnTop,
    this.heavyCpuPercent = 25,
    this.heavyMemoryMb = 750,
  });

  final int refreshSeconds;
  final WidgetMetric widgetMetric;

  /// Where the floating widget sits relative to other windows.
  final WidgetLayerMode widgetLayerMode;
  final int heavyCpuPercent;
  final int heavyMemoryMb;

  MonitoringSettings copyWith({
    int? refreshSeconds,
    WidgetMetric? widgetMetric,
    WidgetLayerMode? widgetLayerMode,
    int? heavyCpuPercent,
    int? heavyMemoryMb,
  }) {
    return MonitoringSettings(
      refreshSeconds: refreshSeconds ?? this.refreshSeconds,
      widgetMetric: widgetMetric ?? this.widgetMetric,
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
        widgetLayerMode,
        heavyCpuPercent,
        heavyMemoryMb,
      ];
}
