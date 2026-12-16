import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/windows/win32_process_service.dart';
import '../../../app_blocker/presentation/cubit/blocker_cubit.dart';
import '../cubit/process_cubit.dart';
import '../cubit/process_state.dart';

class ProcessMonitorView extends StatelessWidget {
  const ProcessMonitorView({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.quvlox;

    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tokens.borderSubtle, width: 1),
      ),
      padding: const EdgeInsets.all(16),
      child: BlocBuilder<ProcessCubit, ProcessState>(
        builder: (context, state) {
          final apps = state.filteredApps;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // Toolbar: Search + Filter Chips + Sort Dropdown
              Row(
                children: <Widget>[
                  SizedBox(
                    width: 280,
                    child: TextField(
                      onChanged: context.read<ProcessCubit>().setSearchQuery,
                      decoration: const InputDecoration(
                        hintText: 'Search app, .exe, or PID...',
                        prefixIcon: Icon(Icons.search_rounded, size: 18),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  _FilterChipButton(
                    label: 'All (${state.allApps.length})',
                    selected: state.filterMode == ProcessFilterMode.all,
                    onTap: () => context
                        .read<ProcessCubit>()
                        .setFilterMode(ProcessFilterMode.all),
                  ),
                  const SizedBox(width: 6),
                  _FilterChipButton(
                    label:
                        'Background / Tray (${state.backgroundAppCount})',
                    selected:
                        state.filterMode == ProcessFilterMode.backgroundOnly,
                    onTap: () => context
                        .read<ProcessCubit>()
                        .setFilterMode(ProcessFilterMode.backgroundOnly),
                  ),
                  const SizedBox(width: 6),
                  _FilterChipButton(
                    label: 'Heavy RAM (>150 MB)',
                    selected: state.filterMode == ProcessFilterMode.heavyRam,
                    onTap: () => context
                        .read<ProcessCubit>()
                        .setFilterMode(ProcessFilterMode.heavyRam),
                  ),
                  const Spacer(),
                  DropdownButton<ProcessSortField>(
                    value: state.sortField,
                    underline: const SizedBox.shrink(),
                    dropdownColor: tokens.surfaceElevated,
                    items: const <DropdownMenuItem<ProcessSortField>>[
                      DropdownMenuItem(
                        value: ProcessSortField.ram,
                        child: Text('Sort: RAM Usage'),
                      ),
                      DropdownMenuItem(
                        value: ProcessSortField.cpu,
                        child: Text('Sort: CPU %'),
                      ),
                      DropdownMenuItem(
                        value: ProcessSortField.instances,
                        child: Text('Sort: Process Count'),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        context.read<ProcessCubit>().setSortField(val);
                      }
                    },
                  ),
                ],
              ),
              if (state.statusMessage != null || state.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: _FeedbackBanner(
                    message: state.errorMessage ?? state.statusMessage!,
                    isError: state.errorMessage != null,
                  ),
                ),
              const SizedBox(height: 12),
              // Table Header
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: tokens.surfaceSubtle,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: tokens.borderSubtle, width: 1),
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      flex: 4,
                      child: Text(
                        'GROUPED APPLICATION',
                        style: AppTheme.mono(
                          context,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 90,
                      child: Text(
                        'INSTANCES',
                        style: AppTheme.mono(
                          context,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 110,
                      child: Text(
                        'RAM (MB)',
                        style: AppTheme.mono(
                          context,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 85,
                      child: Text(
                        'CPU %',
                        style: AppTheme.mono(
                          context,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 210),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // Grouped Process Rows
              Expanded(
                child: state.isLoading
                    ? Center(
                        child: CircularProgressIndicator(color: tokens.primary),
                      )
                    : ListView.separated(
                        itemCount: apps.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 6),
                        itemBuilder: (context, index) {
                          return _GroupedAppRow(app: apps[index]);
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _GroupedAppRow extends StatelessWidget {
  const _GroupedAppRow({required this.app});

  final GroupedAppProcess app;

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
            flex: 4,
            child: Row(
              children: <Widget>[
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: tokens.surface,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: tokens.borderSubtle, width: 1),
                  ),
                  child: Icon(
                    app.isProtected
                        ? Icons.shield_outlined
                        : (app.isBackgroundOrTray
                            ? Icons.layers_outlined
                            : Icons.apps_rounded),
                    size: 16,
                    color: app.isProtected
                        ? tokens.info
                        : (app.isBackgroundOrTray
                            ? tokens.warning
                            : tokens.primary),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              app.displayName,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          if (app.isProtected)
                            _StatusTag(
                              label: 'PROTECTED',
                              bg: tokens.infoSubtle,
                              fg: tokens.info,
                            )
                          else if (app.isBackgroundOrTray)
                            _StatusTag(
                              label: 'BACKGROUND / TRAY',
                              bg: tokens.warningSubtle,
                              fg: tokens.warning,
                            ),
                        ],
                      ),
                      Text(
                        '${app.executableName} • PIDs: ${app.pids.take(4).join(", ")}${app.pids.length > 4 ? "..." : ""}',
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.mono(
                          context,
                          fontSize: 11,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 90,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: tokens.borderSubtle, width: 1),
                ),
                child: Text(
                  '${app.instanceCount}x',
                  style: AppTheme.mono(
                    context,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 110,
            child: Text(
              '${app.totalRamMb.toStringAsFixed(1)} MB',
              style: AppTheme.mono(
                context,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: app.totalRamMb > 500
                    ? tokens.warning
                    : tokens.textPrimary,
              ),
            ),
          ),
          SizedBox(
            width: 85,
            child: Text(
              '${app.cpuPercent.toStringAsFixed(1)}%',
              style: AppTheme.mono(
                context,
                fontSize: 12,
                color: app.cpuPercent > 25
                    ? tokens.accent
                    : tokens.textSecondary,
              ),
            ),
          ),
          // Freeze & Kill Process Tree CTAs (reserved Terracotta Coral accent)
          SizedBox(
            width: 210,
            child: app.isProtected
                ? Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      'System Core Locked',
                      style: TextStyle(
                        fontSize: 11,
                        color: tokens.disabledText,
                      ),
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: <Widget>[
                      OutlinedButton(
                        onPressed: () {
                          context
                              .read<BlockerCubit>()
                              .addBlockedExecutable(app.executableName);
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: tokens.accent,
                          side: BorderSide(color: tokens.accent, width: 1),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        child: const Text(
                          'Freeze',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      FilledButton(
                        onPressed: () => _confirmKillTree(context, app),
                        style: FilledButton.styleFrom(
                          backgroundColor: tokens.accent,
                          foregroundColor: tokens.onAccent,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        child: const Text(
                          'Kill Tree',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmKillTree(
    BuildContext context,
    GroupedAppProcess app,
  ) async {
    final tokens = context.quvlox;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            'Kill Process Tree?',
            style: AppTheme.display(dialogContext, fontSize: 18),
          ),
          content: Text(
            'Terminate all ${app.instanceCount} instance(s) of "${app.executableName}" and reclaim ~${app.totalRamMb.toStringAsFixed(1)} MB of RAM?',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                'Cancel',
                style: TextStyle(color: tokens.textSecondary),
              ),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: tokens.accent,
                foregroundColor: tokens.onAccent,
              ),
              child: const Text('Kill Process Tree'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && context.mounted) {
      await context.read<ProcessCubit>().killProcessTree(app);
    }
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.quvlox;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? tokens.primary : tokens.surfaceSubtle,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: selected ? tokens.primary : tokens.borderSubtle,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? tokens.onPrimary : tokens.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _StatusTag extends StatelessWidget {
  const _StatusTag({
    required this.label,
    required this.bg,
    required this.fg,
  });

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: AppTheme.mono(
          context,
          fontSize: 9,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}

class _FeedbackBanner extends StatelessWidget {
  const _FeedbackBanner({
    required this.message,
    required this.isError,
  });

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final tokens = context.quvlox;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isError ? tokens.errorSubtle : tokens.successSubtle,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isError ? tokens.error : tokens.success,
          width: 1,
        ),
      ),
      child: Text(
        message,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isError ? tokens.error : tokens.success,
        ),
      ),
    );
  }
}
