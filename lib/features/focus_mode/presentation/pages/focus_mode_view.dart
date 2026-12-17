import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../../process_manager/presentation/cubit/process_cubit.dart';
import '../../../process_manager/presentation/cubit/process_state.dart';
import '../../../ram_optimizer/presentation/cubit/optimizer_cubit.dart';
import '../../../ram_optimizer/presentation/cubit/optimizer_state.dart';
import '../cubit/focus_mode_cubit.dart';
import '../cubit/focus_mode_state.dart';

class FocusModeView extends StatefulWidget {
  const FocusModeView({super.key});

  @override
  State<FocusModeView> createState() => _FocusModeViewState();
}

class _FocusModeViewState extends State<FocusModeView> {
  final TextEditingController _exeController = TextEditingController();

  @override
  void dispose() {
    _exeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.quvlox;

    return BlocBuilder<FocusModeCubit, FocusModeState>(
      builder: (context, state) {
        return Row(
          children: <Widget>[
            // Left Column: Master Toggle + Automation Pipeline Configuration
            Expanded(
              flex: 5,
              child: Container(
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: state.isActive
                        ? tokens.primary
                        : tokens.borderSubtle,
                    width: 1,
                  ),
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    // Master Status Banner
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: state.isActive
                            ? tokens.successSubtle
                            : tokens.surfaceSubtle,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: state.isActive
                              ? tokens.success
                              : tokens.borderSubtle,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          Icon(
                            state.isActive
                                ? Icons.bolt_rounded
                                : Icons.sports_esports_outlined,
                            size: 26,
                            color: state.isActive
                                ? tokens.success
                                : tokens.primary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  state.isActive
                                      ? 'FOCUS & GAMING MODE ACTIVE'
                                      : 'Focus & Gaming Mode Standby',
                                  style: AppTheme.display(
                                    context,
                                    fontSize: 16,
                                    color: state.isActive
                                        ? tokens.success
                                        : tokens.textPrimary,
                                  ),
                                ),
                                Text(
                                  state.isActive
                                      ? '${state.activeAffectedApps.length} app(s) frozen • Click Deactivate to restore all apps & Power Plan.'
                                      : 'One click freezes heavy apps, purges RAM, and switches Windows Power Plan.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: tokens.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          FilledButton.icon(
                            onPressed: state.isTransitioning
                                ? null
                                : () => context
                                    .read<FocusModeCubit>()
                                    .toggleFocusMode(),
                            style: FilledButton.styleFrom(
                              backgroundColor: state.isActive
                                  ? tokens.accent
                                  : tokens.primary,
                              foregroundColor: state.isActive
                                  ? tokens.onAccent
                                  : tokens.onPrimary,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 14,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            icon: Icon(
                              state.isActive
                                  ? Icons.stop_circle_outlined
                                  : Icons.play_arrow_rounded,
                              size: 18,
                            ),
                            label: Text(
                              state.isTransitioning
                                  ? 'Applying...'
                                  : (state.isActive
                                      ? 'Deactivate & Restore'
                                      : 'Activate Focus Mode'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (state.statusMessage != null) ...<Widget>[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.infoSubtle,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: tokens.info, width: 1),
                        ),
                        child: Text(
                          state.statusMessage!,
                          style: AppTheme.mono(
                            context,
                            fontSize: 11,
                            color: tokens.info,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Text(
                      'AUTOMATION PIPELINE CONTROLS',
                      style: AppTheme.mono(
                        context,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: tokens.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _ConfigSwitchRow(
                      title: 'Freeze Method: True Suspend (0.0% CPU)',
                      subtitle: state.useSuspendMode
                          ? 'Uses NtSuspendProcess (freezes apps to 0% CPU, restores tabs cleanly on exit).'
                          : 'Uses Windows 11 EcoQoS Efficiency Mode (keeps apps alive at lowest priority).',
                      value: state.useSuspendMode,
                      onChanged: state.isActive
                          ? null
                          : (v) => context
                              .read<FocusModeCubit>()
                              .setUseSuspendMode(v),
                    ),
                    const SizedBox(height: 8),
                    _ConfigSwitchRow(
                      title: 'Purge Standby RAM on Activation',
                      subtitle:
                          'Runs psapi.dll EmptyWorkingSet immediately when Focus Mode starts.',
                      value: state.purgeRamOnActivate,
                      onChanged: (v) => context
                          .read<FocusModeCubit>()
                          .setPurgeRamOnActivate(v),
                    ),
                    const SizedBox(height: 8),
                    _ConfigSwitchRow(
                      title: 'Switch Power Plan & Restore Automatically',
                      subtitle:
                          'Activates selected Windows Power Plan and reverts to previous plan when turned OFF.',
                      value: state.switchPowerPlanOnActivate,
                      onChanged: (v) => context
                          .read<FocusModeCubit>()
                          .setSwitchPowerPlanOnActivate(v),
                    ),
                    if (state.switchPowerPlanOnActivate) ...<Widget>[
                      const SizedBox(height: 8),
                      BlocBuilder<OptimizerCubit, OptimizerState>(
                        builder: (context, optState) {
                          final plans = optState.powerPlans;
                          final validValue = plans.any(
                            (p) => p.guid == state.targetPowerPlanGuid,
                          )
                              ? state.targetPowerPlanGuid
                              : '';
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.surfaceSubtle,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: tokens.borderSubtle,
                                width: 1,
                              ),
                            ),
                            child: Row(
                              children: <Widget>[
                                Text(
                                  'Target Power Plan:',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: tokens.textSecondary,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: DropdownButton<String>(
                                    value: validValue,
                                    isExpanded: true,
                                    underline: const SizedBox.shrink(),
                                    dropdownColor: tokens.surfaceElevated,
                                    items: <DropdownMenuItem<String>>[
                                      const DropdownMenuItem<String>(
                                        value: '',
                                        child: Text(
                                          'Auto: High Performance Preset',
                                        ),
                                      ),
                                      ...plans.map(
                                        (p) => DropdownMenuItem<String>(
                                          value: p.guid,
                                          child: Text(p.name),
                                        ),
                                      ),
                                    ],
                                    onChanged: (guid) {
                                      if (guid != null) {
                                        context
                                            .read<FocusModeCubit>()
                                            .setTargetPowerPlanGuid(guid);
                                      }
                                    },
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(width: 14),
            // Right Column: Target Apps List + Quick-Add from Running Apps
            Expanded(
              flex: 4,
              child: Container(
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: tokens.borderSubtle, width: 1),
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Apps to Freeze During Focus (${state.targetExecutables.length})',
                      style: AppTheme.display(context, fontSize: 15),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: TextField(
                            controller: _exeController,
                            decoration: const InputDecoration(
                              hintText: 'Add .exe (e.g. discord.exe)',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: () {
                            final text = _exeController.text.trim();
                            if (text.isEmpty) return;
                            context
                                .read<FocusModeCubit>()
                                .addTargetExecutable(text);
                            _exeController.clear();
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: tokens.primary,
                            foregroundColor: tokens.onPrimary,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                          ),
                          child: const Text('Add'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Quick-add from heavy running apps
                    BlocBuilder<ProcessCubit, ProcessState>(
                      builder: (context, procState) {
                        final suggestions = procState.allApps
                            .where(
                              (a) =>
                                  !a.isProtected &&
                                  !state.targetExecutables.contains(
                                    a.executableName.toLowerCase(),
                                  ),
                            )
                            .take(5)
                            .toList();
                        if (suggestions.isEmpty) return const SizedBox.shrink();
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'QUICK ADD RUNNING APPS',
                              style: AppTheme.mono(
                                context,
                                fontSize: 10,
                                color: tokens.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: suggestions.map((app) {
                                return ActionChip(
                                  label: Text(
                                    '+ ${app.displayName}',
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                  onPressed: () => context
                                      .read<FocusModeCubit>()
                                      .addTargetExecutable(app.executableName),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 10),
                          ],
                        );
                      },
                    ),
                    Expanded(
                      child: ListView.separated(
                        itemCount: state.targetExecutables.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 6),
                        itemBuilder: (context, idx) {
                          final exe = state.targetExecutables[idx];
                          final isCurrentlyFrozen =
                              state.activeAffectedApps.contains(exe);
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.surfaceSubtle,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isCurrentlyFrozen
                                    ? tokens.warning
                                    : tokens.borderSubtle,
                                width: 1,
                              ),
                            ),
                            child: Row(
                              children: <Widget>[
                                Icon(
                                  isCurrentlyFrozen
                                      ? Icons.pause_circle_filled_rounded
                                      : Icons.apps_rounded,
                                  size: 16,
                                  color: isCurrentlyFrozen
                                      ? tokens.warning
                                      : tokens.textSecondary,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    exe,
                                    style: AppTheme.mono(
                                      context,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (isCurrentlyFrozen)
                                  Text(
                                    'FROZEN',
                                    style: AppTheme.mono(
                                      context,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      color: tokens.warning,
                                    ),
                                  ),
                                IconButton(
                                  tooltip: 'Remove from Focus Profile',
                                  visualDensity: VisualDensity.compact,
                                  onPressed: state.isActive
                                      ? null
                                      : () => context
                                          .read<FocusModeCubit>()
                                          .removeTargetExecutable(exe),
                                  icon: Icon(
                                    Icons.close_rounded,
                                    size: 16,
                                    color: tokens.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ConfigSwitchRow extends StatelessWidget {
  const _ConfigSwitchRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.quvlox;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: tokens.surfaceSubtle,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: tokens.borderSubtle, width: 1),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 11, color: tokens.textSecondary),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            activeThumbColor: tokens.primary,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
