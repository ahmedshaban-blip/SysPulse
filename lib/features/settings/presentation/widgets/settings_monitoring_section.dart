import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/maintenance_settings.dart';
import '../../domain/entities/network_metric_mode.dart';
import '../../domain/entities/widget_layer_mode.dart';
import '../../domain/entities/widget_metric.dart';
import '../cubit/settings_cubit.dart';
import '../cubit/settings_state.dart';
import '../../../../core/l10n/l10n_fill.dart';
import '../l10n/settings_strings.dart';
import 'settings_choice_tile.dart';
import 'settings_number_field.dart';
import 'settings_toggle_tile.dart';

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
    final MaintenanceSettings maintenance = state.maintenance;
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
        SettingsChoiceTile<NetworkMetricMode>(
          label: strings.networkSpeed,
          value: state.monitoring.networkMetricMode,
          choices: <SettingsChoice<NetworkMetricMode>>[
            SettingsChoice<NetworkMetricMode>(
              value: NetworkMetricMode.downloadOnly,
              label: strings.networkDownload,
            ),
            SettingsChoice<NetworkMetricMode>(
              value: NetworkMetricMode.uploadOnly,
              label: strings.networkUpload,
            ),
            SettingsChoice<NetworkMetricMode>(
              value: NetworkMetricMode.both,
              label: strings.networkBoth,
            ),
          ],
          onSelected: cubit.setNetworkMetricMode,
        ),
        SettingsToggleTile(
          label: strings.networkSpeedCompact,
          value: state.monitoring.showCompactNetworkSpeed,
          onChanged: cubit.setShowCompactNetworkSpeed,
        ),
        SettingsToggleTile(
          label: strings.networkSpeedExpanded,
          value: state.monitoring.showExpandedNetworkSpeed,
          onChanged: cubit.setShowExpandedNetworkSpeed,
        ),
        const Divider(height: 24),
        Text(
          strings.maintenance,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        SettingsToggleTile(
          label: strings.weeklyCleanup,
          value: maintenance.weeklyTempCleanupEnabled,
          onChanged: cubit.setWeeklyTempCleanupEnabled,
        ),
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 4),
          child: Text(
            strings.weeklyCleanupHint,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        Text(
          maintenance.lastTempCleanupAt == null
              ? strings.lastCleanupNever
              : fillTemplate(strings.lastCleanupAt, <String, String>{
                  'when': maintenance.lastTempCleanupAt!.toLocal().toString(),
                }),
          style: Theme.of(context).textTheme.bodySmall,
        ),
        SettingsToggleTile(
          label: strings.idlePurge,
          value: maintenance.purgeRamOnIdleEnabled,
          onChanged: cubit.setPurgeRamOnIdleEnabled,
        ),
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 4),
          child: Text(
            strings.idlePurgeHint,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        SettingsToggleTile(
          label: strings.focusPurge,
          value: maintenance.purgeRamOnFocusModeStart,
          onChanged: cubit.setPurgeRamOnFocusModeStart,
        ),
      ],
    );
  }
}
