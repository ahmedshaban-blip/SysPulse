import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/widget_layer_mode.dart';
import '../../domain/entities/widget_metric.dart';
import '../cubit/settings_cubit.dart';
import '../cubit/settings_state.dart';
import '../l10n/settings_strings.dart';
import 'settings_choice_tile.dart';
import 'settings_number_field.dart';

/// Monitoring: how often the app samples, what the widget shows, and where the
/// line for "this app is heavy" sits.
class SettingsMonitoringSection extends StatelessWidget {
  const SettingsMonitoringSection({
    super.key,
    required this.state,
    required this.strings,
  });

  final SettingsState state;
  final SettingsStrings strings;

  @override
  Widget build(BuildContext context) {
    final SettingsCubit cubit = context.read<SettingsCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SettingsNumberField(
          label: strings.refreshInterval,
          value: state.monitoring.refreshSeconds,
          suffix: strings.seconds,
          onSubmitted: cubit.setRefreshSeconds,
        ),
        SettingsNumberField(
          label: strings.heavyCpu,
          value: state.monitoring.heavyCpuPercent,
          suffix: strings.percent,
          onSubmitted: cubit.setHeavyCpuPercent,
        ),
        SettingsNumberField(
          label: strings.heavyMemory,
          value: state.monitoring.heavyMemoryMb,
          suffix: strings.megabytes,
          onSubmitted: cubit.setHeavyMemoryMb,
        ),
        const Divider(height: 24),
        SettingsChoiceTile<WidgetMetric>(
          label: strings.widgetMetric,
          value: state.monitoring.widgetMetric,
          choices: <SettingsChoice<WidgetMetric>>[
            SettingsChoice<WidgetMetric>(
              value: WidgetMetric.cpu,
              label: strings.metricCpu,
            ),
            SettingsChoice<WidgetMetric>(
              value: WidgetMetric.memory,
              label: strings.metricMemory,
            ),
            SettingsChoice<WidgetMetric>(
              value: WidgetMetric.both,
              label: strings.metricBoth,
            ),
          ],
          onSelected: cubit.setWidgetMetric,
        ),
        SettingsChoiceTile<WidgetLayerMode>(
          label: strings.widgetLayer,
          value: state.monitoring.widgetLayerMode,
          choices: <SettingsChoice<WidgetLayerMode>>[
            SettingsChoice<WidgetLayerMode>(
              value: WidgetLayerMode.alwaysOnTop,
              label: strings.layerAlwaysOnTop,
            ),
            SettingsChoice<WidgetLayerMode>(
              value: WidgetLayerMode.desktopOnly,
              label: strings.layerDesktopOnly,
            ),
          ],
          onSelected: cubit.setWidgetLayerMode,
        ),
      ],
    );
  }
}
