import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:window_manager/window_manager.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/windows/network_speed.dart';
import '../../../../core/l10n/app_strings_context.dart';
import '../../../../core/l10n/l10n_fill.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import 'title_bar_action_button.dart';
import 'title_bar_theme_toggle.dart';
import 'widget_mode_button.dart';
import '../../../disk_cleaner/presentation/cubit/cleaner_cubit.dart';
import '../../../disk_cleaner/presentation/cubit/cleaner_state.dart';
import '../../../overlay_widget/presentation/cubit/overlay_cubit.dart';
import '../../../overlay_widget/presentation/cubit/overlay_state.dart'
    as overlay;
import '../../../ram_optimizer/presentation/cubit/optimizer_cubit.dart';
import '../../../solo_mode/presentation/widgets/solo_active_pill.dart';
import '../../../ram_optimizer/presentation/cubit/optimizer_state.dart';
import '../../../settings/domain/entities/network_metric_mode.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../../../settings/presentation/cubit/settings_state.dart';

class CustomTitleBar extends StatelessWidget {
  const CustomTitleBar({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.quvlox;

    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: tokens.surface,
        border: Border(
          bottom: BorderSide(color: tokens.borderSubtle, width: 1),
        ),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: DragToMoveArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: tokens.primary,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Icon(
                        Icons.monitor_heart_outlined,
                        size: 15,
                        color: tokens.onPrimary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'SysPulse',
                      style: AppTheme.display(context, fontSize: 15),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.surfaceSubtle,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: tokens.borderSubtle,
                          width: 1,
                        ),
                      ),
                      child: Text(
                        'QUVLOX TELEMETRY',
                        style: AppTheme.mono(
                          context,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
                    const Spacer(),
                    const Flexible(child: _LiveHeaderTelemetryStrip()),
                  ],
                ),
              ),
            ),
          ),
          // Solo Mode, while it runs: visible on every surface, one click to stop.
          const SoloActivePill(),
          // Settings: a surface of this shell, next to the other tabs.
          BlocBuilder<OverlayCubit, overlay.OverlayState>(
            builder: (context, overlayState) {
              final bool isOpen =
                  overlayState.activeTab == overlay.DashboardTab.settings;
              return TitleBarActionButton(
                tooltip: context.appStrings.settings,
                icon: isOpen ? Icons.settings : Icons.settings_outlined,
                isActive: isOpen,
                onTap: () => isOpen
                    ? context.read<OverlayCubit>().closeSettings()
                    : context.read<OverlayCubit>().openSettings(),
              );
            },
          ),
          // Floating Screen Widget: hides it in one click, or offers the two
          // places it can sit before showing it.
          const WidgetModeButton(),
          // Theme Mode Toggle (the same setting the settings screen owns)
          const TitleBarThemeToggle(),
          // Dedicated Minimize to System Tray
          TitleBarActionButton(
            tooltip: context.appStrings.minimizeToTray,
            icon: Icons.south_east_rounded,
            onTap: () => context.read<OverlayCubit>().hideToSystemTray(),
          ),
          const SizedBox(width: 4),
          // Minimize to Taskbar
          TitleBarActionButton(
            tooltip: context.appStrings.minimize,
            icon: Icons.minimize_rounded,
            onTap: () async {
              if (Platform.isWindows) {
                await windowManager.minimize();
              }
            },
          ),
          // Maximize / Restore
          TitleBarActionButton(
            tooltip: context.appStrings.maximize,
            icon: Icons.crop_square_rounded,
            onTap: () async {
              if (Platform.isWindows) {
                if (await windowManager.isMaximized()) {
                  await windowManager.unmaximize();
                } else {
                  await windowManager.maximize();
                }
              }
            },
          ),
          // Hide to System Tray (keeps Watchdog & Floating Widget active)
          TitleBarActionButton(
            tooltip: context.appStrings.hideToTrayWatchdog,
            icon: Icons.close_rounded,
            isDestructive: true,
            onTap: () => context.read<OverlayCubit>().hideToSystemTray(),
          ),
          const SizedBox(width: 6),
        ],
      ),
    );
  }
}

class _LiveHeaderTelemetryStrip extends StatelessWidget {
  const _LiveHeaderTelemetryStrip();

  @override
  Widget build(BuildContext context) {
    final tokens = context.quvlox;
    final SettingsState settingsState = context.watch<SettingsCubit>().state;
    final NetworkMetricMode networkMode =
        settingsState.monitoring.networkMetricMode;

    return BlocBuilder<OptimizerCubit, OptimizerState>(
      builder: (context, optState) {
        return BlocBuilder<CleanerCubit, CleanerState>(
          builder: (context, cleanState) {
            final mem = optState.memoryStats;
            final NetworkSpeedStats net = optState.networkSpeed;
            // Shrinks instead of overflowing when the window is narrow: the
            // strip keeps every value, the type just gets smaller.
            return FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                _HeaderMetricPill(
                  label: context.appStrings.cpu,
                  value: '${optState.cpuPercent.toStringAsFixed(1)}%',
                  valueColor: optState.cpuPercent > 80
                      ? tokens.accent
                      : tokens.textPrimary,
                ),
                const SizedBox(width: 8),
                _HeaderMetricPill(
                  label: context.appStrings.ram,
                  value:
                      '${mem.usedPercent.toStringAsFixed(0)}% (${mem.usedGb.toStringAsFixed(1)}/${mem.totalGb.toStringAsFixed(1)} GB)',
                  valueColor:
                      mem.usedPercent > 80 ? tokens.accent : tokens.primary,
                ),
                const SizedBox(width: 8),
                _HeaderMetricPill(
                  label: fillTemplate(
                      context.appStrings.diskFree, <String, String>{
                    'letter': context.appStrings.driveLetter,
                  }),
                  value: fillTemplate(
                    context.appStrings.diskFreeValue,
                    <String, String>{
                      'gb': cleanState.driveStats.freeGb.toStringAsFixed(1),
                    },
                  ),
                  valueColor: tokens.textPrimary,
                ),
                if (networkMode.showsDownload) ...<Widget>[
                  const SizedBox(width: 8),
                  _HeaderMetricPill(
                    label: context.appStrings.networkDownArrow,
                    value: formatSpeed(net.downloadBytesPerSec),
                    valueColor: tokens.textPrimary,
                  ),
                ],
                if (networkMode.showsUpload) ...<Widget>[
                  const SizedBox(width: 8),
                  _HeaderMetricPill(
                    label: context.appStrings.networkUpArrow,
                    value: formatSpeed(net.uploadBytesPerSec),
                    valueColor: tokens.textPrimary,
                  ),
                ],
                const SizedBox(width: 12),
              ],
              ),
            );
          },
        );
      },
    );
  }
}

class _HeaderMetricPill extends StatelessWidget {
  const _HeaderMetricPill({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final tokens = context.quvlox;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: tokens.surfaceSubtle,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: tokens.borderSubtle, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            '$label ',
            style: AppTheme.mono(
              context,
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: tokens.textSecondary,
            ),
          ),
          Text(
            value,
            style: AppTheme.mono(
              context,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}
