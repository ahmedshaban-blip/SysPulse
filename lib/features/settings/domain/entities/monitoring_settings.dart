import 'package:equatable/equatable.dart';

import 'widget_metric.dart';

class MonitoringSettings extends Equatable {
  const MonitoringSettings({
    this.refreshSeconds = 2,
    this.widgetMetric = WidgetMetric.both,
    this.heavyCpuPercent = 25,
    this.heavyMemoryMb = 750,
  });

  final int refreshSeconds;
  final WidgetMetric widgetMetric;
  final int heavyCpuPercent;
  final int heavyMemoryMb;

  MonitoringSettings copyWith({
    int? refreshSeconds,
    WidgetMetric? widgetMetric,
    int? heavyCpuPercent,
    int? heavyMemoryMb,
  }) {
    return MonitoringSettings(
      refreshSeconds: refreshSeconds ?? this.refreshSeconds,
      widgetMetric: widgetMetric ?? this.widgetMetric,
      heavyCpuPercent: heavyCpuPercent ?? this.heavyCpuPercent,
      heavyMemoryMb: heavyMemoryMb ?? this.heavyMemoryMb,
    );
  }

  @override
  List<Object?> get props =>
      <Object?>[refreshSeconds, widgetMetric, heavyCpuPercent, heavyMemoryMb];
}
