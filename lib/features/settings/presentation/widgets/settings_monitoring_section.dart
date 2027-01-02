import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/maintenance_interval.dart';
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
          value: maintenance.tempCleanupEnabled,
          onChanged: cubit.setTempCleanupEnabled,
        ),
        // The choices stay on screen when the cleanup is off, dimmed and out
        // of reach: the user can see what they are switching on before they
        // switch it on.
        Opacity(
          opacity: maintenance.tempCleanupEnabled ? 1.0 : 0.45,
          child: IgnorePointer(
            ignoring: !maintenance.tempCleanupEnabled,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _IntervalChips(
                  interval: maintenance.tempCleanupInterval,
                  strings: strings,
                  onSelected: cubit.setTempCleanupInterval,
                ),
                if (!maintenance.tempCleanupInterval.isPreset)
                  _CustomIntervalRow(
                    interval: maintenance.tempCleanupInterval,
                    strings: strings,
                    onChanged: cubit.setTempCleanupInterval,
                  ),
                Padding(
                  padding: const EdgeInsets.only(left: 4, top: 4, bottom: 4),
                  child: Text(
                    _nextRunLine(context, strings, maintenance),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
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

/// The presets, with Custom last. Tapping a preset sets it; tapping Custom when
/// a preset is chosen moves to the same unit one step up, which is a value the
/// presets do not cover, and the custom row opens below.
class _IntervalChips extends StatelessWidget {
  const _IntervalChips({
    required this.interval,
    required this.strings,
    required this.onSelected,
  });

  final MaintenanceInterval interval;
  final SettingsStrings strings;
  final ValueChanged<MaintenanceInterval> onSelected;

  @override
  Widget build(BuildContext context) {
    final List<MaintenanceInterval> presets = MaintenanceInterval.presets;
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 4),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: <Widget>[
          for (int i = 0; i < presets.length; i++)
            ChoiceChip(
              label: Text(_presetLabel(strings, i)),
              selected: presets[i] == interval,
              onSelected: (_) => onSelected(presets[i]),
            ),
          ChoiceChip(
            label: Text(strings.intervalCustom),
            selected: !interval.isPreset,
            onSelected: (_) {
              if (interval.isPreset) {
                onSelected(
                  MaintenanceInterval(
                    MaintenanceInterval.clampValue(
                      interval.value + 1,
                      interval.unit,
                    ),
                    interval.unit,
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }
}

String _presetLabel(SettingsStrings strings, int index) {
  switch (index) {
    case 0:
      return strings.intervalEvery15Minutes;
    case 1:
      return strings.intervalEvery30Minutes;
    case 2:
      return strings.intervalHourly;
    case 3:
      return strings.intervalDaily;
    case 4:
      return strings.intervalWeekly;
    default:
      return strings.intervalMonthly;
  }
}

/// The number and the unit, for an interval the presets do not cover.
class _CustomIntervalRow extends StatelessWidget {
  const _CustomIntervalRow({
    required this.interval,
    required this.strings,
    required this.onChanged,
  });

  final MaintenanceInterval interval;
  final SettingsStrings strings;
  final ValueChanged<MaintenanceInterval> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SettingsNumberField(
          label: strings.intervalValueLabel,
          value: interval.value,
          suffix: strings.intervalUnitLabel,
          onSubmitted: (int raw) => onChanged(
            MaintenanceInterval(
              MaintenanceInterval.clampValue(raw, interval.unit),
              interval.unit,
            ),
          ),
        ),
        SettingsChoiceTile<MaintenanceIntervalUnit>(
          label: strings.intervalUnitLabel,
          value: interval.unit,
          choices: <SettingsChoice<MaintenanceIntervalUnit>>[
            SettingsChoice<MaintenanceIntervalUnit>(
              value: MaintenanceIntervalUnit.minutes,
              label: strings.unitMinutes,
            ),
            SettingsChoice<MaintenanceIntervalUnit>(
              value: MaintenanceIntervalUnit.hours,
              label: strings.unitHours,
            ),
            SettingsChoice<MaintenanceIntervalUnit>(
              value: MaintenanceIntervalUnit.days,
              label: strings.unitDays,
            ),
            SettingsChoice<MaintenanceIntervalUnit>(
              value: MaintenanceIntervalUnit.weeks,
              label: strings.unitWeeks,
            ),
            SettingsChoice<MaintenanceIntervalUnit>(
              value: MaintenanceIntervalUnit.months,
              label: strings.unitMonths,
            ),
          ],
          onSelected: (MaintenanceIntervalUnit unit) => onChanged(
            MaintenanceInterval(
              MaintenanceInterval.clampValue(interval.value, unit),
              unit,
            ),
          ),
        ),
      ],
    );
  }
}

/// When the cleanup happens next, in one line that never pretends.
String _nextRunLine(
  BuildContext context,
  SettingsStrings strings,
  MaintenanceSettings maintenance,
) {
  if (!maintenance.tempCleanupEnabled) return strings.maintenanceDisabled;
  final DateTime? last = maintenance.lastTempCleanupAt;
  if (last == null) return strings.maintenanceDueNow;
  final DateTime next = maintenance.tempCleanupInterval.nextDueAt(last);
  if (!DateTime.now().isBefore(next)) return strings.maintenanceDueNow;
  return fillTemplate(strings.maintenanceNextRun, <String, String>{
    'when': _stamp(next.toLocal()),
  });
}

String _stamp(DateTime at) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${at.year}-${two(at.month)}-${two(at.day)} '
      '${two(at.hour)}:${two(at.minute)}';
}
