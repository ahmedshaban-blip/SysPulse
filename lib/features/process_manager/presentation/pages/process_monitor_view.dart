import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/l10n/app_strings_context.dart';
import '../../../../core/l10n/l10n_fill.dart';
import '../l10n/process_strings.dart';
import '../../../../core/windows/win32_process_service.dart';
import '../../../app_blocker/presentation/cubit/blocker_cubit.dart';
import '../cubit/process_cubit.dart';
import '../cubit/process_state.dart';

class ProcessMonitorView extends StatelessWidget {
  const ProcessMonitorView({super.key});

  @override
  Widget build(BuildContext context) {
    final ProcessStrings strings = ProcessStrings.of(languageOf(context));
    context.read<ProcessCubit>().setStrings(strings);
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
              // Toolbar: Search + Filter Chips + Bulk Resume + Sort Dropdown
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  SizedBox(
                    width: 240,
                    child: TextField(
                      onChanged: context.read<ProcessCubit>().setSearchQuery,
                      decoration: InputDecoration(
                        hintText: strings.searchHint,
                        prefixIcon: const Icon(Icons.search_rounded, size: 18),
                      ),
                    ),
                  ),
                  _FilterChipButton(
                    label: fillTemplate(strings.allTab,
                        <String, String>{'n': '${state.allApps.length}'}),
                    selected: state.filterMode == ProcessFilterMode.all,
                    onTap: () => context
                        .read<ProcessCubit>()
                        .setFilterMode(ProcessFilterMode.all),
                  ),
                  _FilterChipButton(
                    label: fillTemplate(strings.backgroundTab,
                        <String, String>{'n': '${state.backgroundAppCount}'}),
                    selected:
                        state.filterMode == ProcessFilterMode.backgroundOnly,
                    onTap: () => context
                        .read<ProcessCubit>()
                        .setFilterMode(ProcessFilterMode.backgroundOnly),
                  ),
                  _FilterChipButton(
                    label: strings.heavyTab,
                    selected: state.filterMode == ProcessFilterMode.heavyRam,
                    onTap: () => context
                        .read<ProcessCubit>()
                        .setFilterMode(ProcessFilterMode.heavyRam),
                  ),
                  _FilterChipButton(
                    label: fillTemplate(strings.managedTab, <String, String>{
                      'n': '${state.managedCount}',
                    }),
                    selected:
                        state.filterMode == ProcessFilterMode.ecoOrSuspended,
                    onTap: () => context
                        .read<ProcessCubit>()
                        .setFilterMode(ProcessFilterMode.ecoOrSuspended),
                  ),
                  if (state.suspendedExecutables.isNotEmpty)
                    OutlinedButton.icon(
                      onPressed: () =>
                          context.read<ProcessCubit>().resumeAllSuspended(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: tokens.primary,
                        side: BorderSide(color: tokens.primary, width: 1),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                      ),
                      icon: const Icon(Icons.play_arrow_rounded, size: 15),
                      label: Text(
                        fillTemplate(strings.resumeAll, <String, String>{
                          'n': '${state.suspendedExecutables.length}'
                        }),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  DropdownButton<ProcessSortField>(
                    value: state.sortField,
                    underline: const SizedBox.shrink(),
                    dropdownColor: tokens.surfaceElevated,
                    items: <DropdownMenuItem<ProcessSortField>>[
                      DropdownMenuItem(
                        value: ProcessSortField.ram,
                        child: Text(strings.sortRam),
                      ),
                      DropdownMenuItem(
                        value: ProcessSortField.cpu,
                        child: Text(strings.sortCpu),
                      ),
                      DropdownMenuItem(
                        value: ProcessSortField.instances,
                        child: Text(strings.sortCount),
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
                    onDismiss: () =>
                        context.read<ProcessCubit>().dismissFeedback(),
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
                        strings.columnApp,
                        style: AppTheme.mono(
                          context,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 68,
                      child: Text(
                        strings.columnProcs,
                        style: AppTheme.mono(
                          context,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 96,
                      child: Text(
                        strings.columnRam,
                        style: AppTheme.mono(
                          context,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 72,
                      child: Text(
                        strings.columnCpu,
                        style: AppTheme.mono(
                          context,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 318,
                      child: Text(
                        strings.columnControls,
                        textAlign: TextAlign.right,
                        style: AppTheme.mono(
                          context,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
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
                          final app = apps[index];
                          return _GroupedAppRow(
                            app: app,
                            isEcoQos: state.isEcoQos(app.executableName),
                            isSuspended: state.isSuspended(app.executableName),
                          );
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
  _GroupedAppRow({
    required this.app,
    required this.isEcoQos,
    required this.isSuspended,
  });

  final GroupedAppProcess app;
  final bool isEcoQos;
  final bool isSuspended;

  @override
  Widget build(BuildContext context) {
    final ProcessStrings strings = ProcessStrings.of(languageOf(context));
    final tokens = context.quvlox;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: tokens.surfaceSubtle,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isSuspended
              ? tokens.warning
              : (isEcoQos ? tokens.success : tokens.borderSubtle),
          width: 1,
        ),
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
                        : (isSuspended
                            ? Icons.pause_circle_outline_rounded
                            : (isEcoQos
                                ? Icons.eco_outlined
                                : (app.isBackgroundOrTray
                                    ? Icons.layers_outlined
                                    : Icons.apps_rounded))),
                    size: 16,
                    color: app.isProtected
                        ? tokens.info
                        : (isSuspended
                            ? tokens.warning
                            : (isEcoQos
                                ? tokens.success
                                : (app.isBackgroundOrTray
                                    ? tokens.warning
                                    : tokens.primary))),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(
                            app.displayName,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          if (app.isProtected)
                            _StatusTag(
                              label: strings.protected,
                              bg: tokens.infoSubtle,
                              fg: tokens.info,
                            )
                          else ...<Widget>[
                            if (isSuspended)
                              _StatusTag(
                                label: strings.suspended,
                                bg: tokens.warningSubtle,
                                fg: tokens.warning,
                              ),
                            if (isEcoQos)
                              _StatusTag(
                                label: strings.eco,
                                bg: tokens.successSubtle,
                                fg: tokens.success,
                              ),
                            if (app.isBackgroundOrTray &&
                                !isSuspended &&
                                !isEcoQos)
                              _StatusTag(
                                label: strings.background,
                                bg: tokens.warningSubtle,
                                fg: tokens.warning,
                              ),
                          ],
                        ],
                      ),
                      Text(
                        fillTemplate(strings.appPids, <String, String>{
                          'app': app.executableName,
                          'pids':
                              '${app.pids.take(4).join(", ")}${app.pids.length > 4 ? "..." : ""}',
                        }),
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
            width: 68,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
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
            width: 96,
            child: Text(
              fillTemplate(strings.ramValue,
                  <String, String>{'mb': app.totalRamMb.toStringAsFixed(1)}),
              style: AppTheme.mono(
                context,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color:
                    app.totalRamMb > 500 ? tokens.warning : tokens.textPrimary,
              ),
            ),
          ),
          SizedBox(
            width: 72,
            child: Text(
              isSuspended ? '0.0%' : '${app.cpuPercent.toStringAsFixed(1)}%',
              style: AppTheme.mono(
                context,
                fontSize: 12,
                color: isSuspended
                    ? tokens.warning
                    : (app.cpuPercent > 25
                        ? tokens.accent
                        : tokens.textSecondary),
              ),
            ),
          ),
          // Execution Controls: EcoQoS | Suspend/Resume | Freeze | Kill Tree
          SizedBox(
            width: 318,
            child: app.isProtected
                ? Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      strings.systemCoreLocked,
                      style: TextStyle(
                        fontSize: 11,
                        color: tokens.disabledText,
                      ),
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: <Widget>[
                      Tooltip(
                        message:
                            isEcoQos ? strings.disableEco : strings.enableEco,
                        child: OutlinedButton(
                          onPressed: () =>
                              context.read<ProcessCubit>().toggleEcoQos(app),
                          style: OutlinedButton.styleFrom(
                            backgroundColor:
                                isEcoQos ? tokens.successSubtle : null,
                            foregroundColor: isEcoQos
                                ? tokens.success
                                : tokens.textSecondary,
                            side: BorderSide(
                              color: isEcoQos
                                  ? tokens.success
                                  : tokens.borderSubtle,
                              width: 1,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 7,
                            ),
                            minimumSize: const Size(52, 30),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              const Icon(Icons.eco_outlined, size: 13),
                              const SizedBox(width: 4),
                              Text(
                                isEcoQos ? strings.ecoOn : strings.ecoShort,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Tooltip(
                        message: isSuspended
                            ? strings.resumeTooltip
                            : strings.suspendTooltip,
                        child: OutlinedButton(
                          onPressed: () =>
                              context.read<ProcessCubit>().toggleSuspend(app),
                          style: OutlinedButton.styleFrom(
                            backgroundColor:
                                isSuspended ? tokens.warningSubtle : null,
                            foregroundColor:
                                isSuspended ? tokens.warning : tokens.primary,
                            side: BorderSide(
                              color:
                                  isSuspended ? tokens.warning : tokens.primary,
                              width: 1,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 7,
                            ),
                            minimumSize: const Size(74, 30),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                isSuspended
                                    ? Icons.play_arrow_rounded
                                    : Icons.pause_rounded,
                                size: 14,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                isSuspended ? strings.resume : strings.suspend,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Tooltip(
                        message: strings.blockTooltip,
                        child: OutlinedButton(
                          onPressed: () {
                            context
                                .read<BlockerCubit>()
                                .addBlockedExecutable(app.executableName);
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: tokens.accent,
                            side: BorderSide(color: tokens.accent, width: 1),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 7,
                            ),
                            minimumSize: const Size(54, 30),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          child: Text(
                            strings.block,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                      FilledButton(
                        onPressed: () => _confirmKillTree(context, app),
                        style: FilledButton.styleFrom(
                          backgroundColor: tokens.accent,
                          foregroundColor: tokens.onAccent,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          minimumSize: const Size(64, 30),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        child: Text(
                          strings.killTree,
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
    final ProcessStrings strings = ProcessStrings.of(languageOf(context));
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            strings.killTitle,
            style: AppTheme.display(dialogContext, fontSize: 18),
          ),
          content: Text(
            fillTemplate(strings.killBody, <String, String>{
              'n': '${app.instanceCount}',
              'app': app.executableName,
              'mb': app.totalRamMb.toStringAsFixed(1)
            }),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                strings.cancel,
                style: TextStyle(color: tokens.textSecondary),
              ),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: tokens.accent,
                foregroundColor: tokens.onAccent,
              ),
              child: Text(strings.killConfirm),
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
  _FilterChipButton({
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
  _StatusTag({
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
  _FeedbackBanner({
    required this.message,
    required this.isError,
    required this.onDismiss,
  });

  final String message;
  final bool isError;
  final VoidCallback onDismiss;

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
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isError ? tokens.error : tokens.success,
              ),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
            onPressed: onDismiss,
            icon: Icon(
              Icons.close_rounded,
              size: 16,
              color: isError ? tokens.error : tokens.success,
            ),
          ),
        ],
      ),
    );
  }
}
