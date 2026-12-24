import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/l10n/app_strings_context.dart';
import '../../../../core/l10n/l10n_fill.dart';
import '../l10n/cleaner_strings.dart';
import '../../../../core/windows/win32_disk_cleaner_service.dart';
import '../../../../core/windows/win32_large_file_hunter_service.dart';
import '../cubit/cleaner_cubit.dart';
import '../cubit/cleaner_state.dart';

class DiskCleanerView extends StatelessWidget {
  const DiskCleanerView({super.key});

  @override
  Widget build(BuildContext context) {
    final CleanerStrings strings = CleanerStrings.of(languageOf(context));
    context.read<CleanerCubit>().setStrings(strings);
    final tokens = context.quvlox;

    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tokens.borderSubtle, width: 1),
      ),
      padding: const EdgeInsets.all(16),
      child: BlocBuilder<CleanerCubit, CleanerState>(
        builder: (context, state) {
          final drive = state.driveStats;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // Sub-Tab Switcher + Drive Space Header
              Row(
                children: <Widget>[
                  _SubTabButton(
                    icon: Icons.cleaning_services_outlined,
                    label: strings.junkTitle,
                    selected:
                        state.activeSubTab == DiskCleanerSubTab.junkCleaner,
                    onTap: () => context
                        .read<CleanerCubit>()
                        .selectSubTab(DiskCleanerSubTab.junkCleaner),
                  ),
                  const SizedBox(width: 8),
                  _SubTabButton(
                    icon: Icons.travel_explore_rounded,
                    label: strings.hunterTitle,
                    selected:
                        state.activeSubTab == DiskCleanerSubTab.largeFileHunter,
                    onTap: () => context
                        .read<CleanerCubit>()
                        .selectSubTab(DiskCleanerSubTab.largeFileHunter),
                  ),
                  const Spacer(),
                  Text(
                    fillTemplate(strings.driveFree, <String, String>{
                      'free': drive.freeGb.toStringAsFixed(1),
                      'total': drive.totalGb.toStringAsFixed(1),
                    }),
                    style: AppTheme.mono(
                      context,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: tokens.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Expanded(
                child: state.activeSubTab == DiskCleanerSubTab.junkCleaner
                    ? _JunkCleanerBody(state: state)
                    : _LargeFileHunterBody(state: state),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _JunkCleanerBody extends StatelessWidget {
  const _JunkCleanerBody({required this.state});
  final CleanerState state;

  @override
  Widget build(BuildContext context) {
    final CleanerStrings strings = CleanerStrings.of(languageOf(context));
    final tokens = context.quvlox;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                fillTemplate(strings.selectedLine, <String, String>{
                  'mb': state.selectedReclaimableMb.toStringAsFixed(1)
                }),
                style: AppTheme.mono(
                  context,
                  fontSize: 12,
                  color: tokens.textSecondary,
                ),
              ),
            ),
            OutlinedButton.icon(
              onPressed: state.isScanning
                  ? null
                  : () => context.read<CleanerCubit>().scanDrive(),
              style: OutlinedButton.styleFrom(
                foregroundColor: tokens.primary,
                side: BorderSide(color: tokens.primary, width: 1),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              ),
              icon: const Icon(Icons.radar_rounded, size: 16),
              label: Text(
                state.isScanning ? strings.scanningDrive : strings.scanDrive,
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed:
                  (state.isCleaning || state.selectedReclaimableBytes == 0)
                      ? null
                      : () => context.read<CleanerCubit>().cleanSelected(),
              style: FilledButton.styleFrom(
                backgroundColor: tokens.primary,
                foregroundColor: tokens.onPrimary,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              ),
              icon: const Icon(Icons.delete_sweep_outlined, size: 17),
              label: Text(
                state.isCleaning
                    ? strings.cleaning
                    : fillTemplate(strings.cleanSelected, <String, String>{
                        'mb': state.selectedReclaimableMb.toStringAsFixed(1)
                      }),
              ),
            ),
          ],
        ),
        if (state.showReportBanner && state.lastReport != null) ...<Widget>[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: tokens.successSubtle,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: tokens.success, width: 1),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    fillTemplate(strings.cleanupComplete, <String, String>{
                      'mb': state.lastReport!.reclaimedMb.toStringAsFixed(1),
                      'files': '${state.lastReport!.deletedFilesCount}',
                      'locked': '${state.lastReport!.skippedLockedCount}'
                    }),
                    style: AppTheme.mono(
                      context,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: tokens.success,
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 24, minHeight: 24),
                  onPressed: () =>
                      context.read<CleanerCubit>().dismissReportBanner(),
                  icon: Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: tokens.success,
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        Expanded(
          child: state.isScanning
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      CircularProgressIndicator(color: tokens.primary),
                      const SizedBox(height: 10),
                      Text(
                        strings.scanJunkNote,
                        style: TextStyle(
                          color: tokens.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                )
              : Row(
                  children: <Widget>[
                    Expanded(
                      child: _TargetCategoryColumn(
                        header: fillTemplate(
                            strings.junkSection, <String, String>{
                          'n': '${state.systemJunkTargets.length}'
                        }),
                        items: state.systemJunkTargets,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _TargetCategoryColumn(
                        header:
                            'ORPHANED APPDATA / PROGRAMDATA (${state.leftoverTargets.length})',
                        items: state.leftoverTargets,
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _LargeFileHunterBody extends StatelessWidget {
  const _LargeFileHunterBody({required this.state});
  final CleanerState state;

  @override
  Widget build(BuildContext context) {
    final CleanerStrings strings = CleanerStrings.of(languageOf(context));
    final tokens = context.quvlox;
    final report = state.huntReport;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text(
              strings.minSize,
              style: TextStyle(fontSize: 12, color: tokens.textSecondary),
            ),
            DropdownButton<int>(
              value: state.minHuntSizeMb,
              underline: const SizedBox.shrink(),
              dropdownColor: tokens.surfaceElevated,
              items: <DropdownMenuItem<int>>[
                DropdownMenuItem(value: 50, child: Text(strings.size50)),
                DropdownMenuItem(value: 100, child: Text(strings.size100)),
                DropdownMenuItem(value: 250, child: Text(strings.size250)),
                DropdownMenuItem(value: 500, child: Text(strings.size500)),
                DropdownMenuItem(value: 1024, child: Text(strings.size1gb)),
              ],
              onChanged: (v) {
                if (v != null) {
                  context.read<CleanerCubit>().setMinHuntSizeMb(v);
                }
              },
            ),
            Text(
              strings.showTop,
              style: TextStyle(fontSize: 12, color: tokens.textSecondary),
            ),
            DropdownButton<int>(
              value: state.maxHuntResults,
              underline: const SizedBox.shrink(),
              dropdownColor: tokens.surfaceElevated,
              items: <DropdownMenuItem<int>>[
                DropdownMenuItem(
                    value: 20,
                    child: Text(fillTemplate(
                        strings.topN, <String, String>{'n': '20'}))),
                DropdownMenuItem(
                    value: 50,
                    child: Text(fillTemplate(
                        strings.topN, <String, String>{'n': '50'}))),
              ],
              onChanged: (v) {
                if (v != null) {
                  context.read<CleanerCubit>().setMaxHuntResults(v);
                }
              },
            ),
            FilledButton.icon(
              onPressed: state.isHunting
                  ? null
                  : () => context.read<CleanerCubit>().huntLargeItems(),
              style: FilledButton.styleFrom(
                backgroundColor: tokens.primary,
                foregroundColor: tokens.onPrimary,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              ),
              icon: const Icon(Icons.search_rounded, size: 16),
              label: Text(
                state.isHunting ? strings.hunting : strings.hunt,
              ),
            ),
            if (report != null)
              Text(
                fillTemplate(strings.scanned,
                    <String, String>{'n': '${report.scannedFilesCount}'}),
                style: AppTheme.mono(
                  context,
                  fontSize: 11,
                  color: tokens.textSecondary,
                ),
              ),
          ],
        ),
        if (state.hunterFeedbackMessage != null) ...<Widget>[
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: tokens.successSubtle,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: tokens.success, width: 1),
            ),
            child: Text(
              state.hunterFeedbackMessage!,
              style: AppTheme.mono(
                context,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: tokens.success,
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        Expanded(
          child: state.isHunting
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      CircularProgressIndicator(color: tokens.primary),
                      const SizedBox(height: 10),
                      Text(
                        strings.scanningHunter,
                        style: TextStyle(
                          color: tokens.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                )
              : Row(
                  children: <Widget>[
                    Expanded(
                      child: _LargeItemsListColumn(
                        header: fillTemplate(
                            strings.largestFiles, <String, String>{
                          'n': '${report?.largestFiles.length ?? 0}'
                        }),
                        emptyText: strings.largestFilesEmpty,
                        items:
                            report?.largestFiles ?? const <LargeStorageItem>[],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _LargeItemsListColumn(
                        header: fillTemplate(
                            strings.heaviestFolders, <String, String>{
                          'n': '${report?.largestFolders.length ?? 0}'
                        }),
                        emptyText: fillTemplate(strings.foldersEmpty,
                            <String, String>{'n': '${state.minHuntSizeMb}'}),
                        items: report?.largestFolders ??
                            const <LargeStorageItem>[],
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _LargeItemsListColumn extends StatelessWidget {
  const _LargeItemsListColumn({
    required this.header,
    required this.emptyText,
    required this.items,
  });

  final String header;
  final String emptyText;
  final List<LargeStorageItem> items;

  @override
  Widget build(BuildContext context) {
    final CleanerStrings strings = CleanerStrings.of(languageOf(context));
    final tokens = context.quvlox;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          header,
          style: AppTheme.mono(
            context,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: tokens.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: items.isEmpty
              ? Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: tokens.surfaceSubtle,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: tokens.borderSubtle, width: 1),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    emptyText,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: tokens.textSecondary, fontSize: 12),
                  ),
                )
              : ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 6),
                  itemBuilder: (context, i) {
                    final item = items[i];
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.surfaceSubtle,
                        borderRadius: BorderRadius.circular(8),
                        border:
                            Border.all(color: tokens.borderSubtle, width: 1),
                      ),
                      child: Row(
                        children: <Widget>[
                          Icon(
                            item.isDirectory
                                ? Icons.folder_outlined
                                : Icons.insert_drive_file_outlined,
                            size: 17,
                            color: tokens.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Row(
                                  children: <Widget>[
                                    Flexible(
                                      child: Text(
                                        item.name,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                        vertical: 1,
                                      ),
                                      decoration: BoxDecoration(
                                        color: tokens.infoSubtle,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        item.category.toUpperCase(),
                                        style: AppTheme.mono(
                                          context,
                                          fontSize: 9,
                                          color: tokens.info,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  item.fullPath,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.mono(
                                    context,
                                    fontSize: 10,
                                    color: tokens.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            item.formattedSize,
                            style: AppTheme.mono(
                              context,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: item.sizeMb >= 500
                                  ? tokens.warning
                                  : tokens.textPrimary,
                            ),
                          ),
                          IconButton(
                            tooltip: strings.openInExplorer,
                            visualDensity: VisualDensity.compact,
                            onPressed: () => context
                                .read<CleanerCubit>()
                                .revealLargeItem(item),
                            icon: Icon(
                              Icons.folder_open_rounded,
                              size: 16,
                              color: tokens.textSecondary,
                            ),
                          ),
                          IconButton(
                            tooltip: strings.deletePermanently,
                            visualDensity: VisualDensity.compact,
                            onPressed: () => _confirmDeleteItem(context, item),
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              size: 16,
                              color: tokens.accent,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Future<void> _confirmDeleteItem(
    BuildContext context,
    LargeStorageItem item,
  ) async {
    final tokens = context.quvlox;
    final CleanerStrings strings = CleanerStrings.of(languageOf(context));
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            fillTemplate(strings.deleteTitle, <String, String>{
              'kind': item.isDirectory ? strings.folder : strings.file,
            }),
            style: AppTheme.display(dialogContext, fontSize: 17),
          ),
          content: Text(
            fillTemplate(strings.deleteBody, <String, String>{
              'name': item.name,
              'size': item.formattedSize,
              'path': item.fullPath,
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
              child: Text(strings.deletePermanently),
            ),
          ],
        );
      },
    );

    if (confirmed == true && context.mounted) {
      await context.read<CleanerCubit>().deleteLargeItem(item);
    }
  }
}

class _TargetCategoryColumn extends StatelessWidget {
  const _TargetCategoryColumn({
    required this.header,
    required this.items,
  });

  final String header;
  final List<CleanupTargetItem> items;

  @override
  Widget build(BuildContext context) {
    final CleanerStrings strings = CleanerStrings.of(languageOf(context));
    final tokens = context.quvlox;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          header,
          style: AppTheme.mono(
            context,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: tokens.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: items.isEmpty
              ? Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: tokens.surfaceSubtle,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: tokens.borderSubtle, width: 1),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    strings.scanPrompt,
                    style: TextStyle(
                      color: tokens.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                )
              : ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final isSafe = item.riskLevel == CleanupRiskLevel.safe;

                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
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
                          Checkbox(
                            value: item.isSelected,
                            activeColor: tokens.primary,
                            onChanged: (val) => context
                                .read<CleanerCubit>()
                                .toggleTargetSelection(
                                  item.id,
                                  val ?? false,
                                ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Row(
                                  children: <Widget>[
                                    Flexible(
                                      child: Text(
                                        item.title,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                        vertical: 1,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isSafe
                                            ? tokens.successSubtle
                                            : tokens.warningSubtle,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        isSafe
                                            ? strings.riskSafe
                                            : strings.riskModerate,
                                        style: AppTheme.mono(
                                          context,
                                          fontSize: 9,
                                          fontWeight: FontWeight.w700,
                                          color: isSafe
                                              ? tokens.success
                                              : tokens.warning,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  fillTemplate(
                                      strings.itemSubtitle, <String, String>{
                                    'subtitle': item.subtitle,
                                    'n': '${item.fileCount}'
                                  }),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.mono(
                                    context,
                                    fontSize: 10,
                                    color: tokens.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            fillTemplate(strings.sizeMb, <String, String>{
                              'mb': item.sizeMb.toStringAsFixed(1)
                            }),
                            style: AppTheme.mono(
                              context,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _SubTabButton extends StatelessWidget {
  const _SubTabButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.quvlox;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? tokens.primary : tokens.surfaceSubtle,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? tokens.primary : tokens.borderSubtle,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              icon,
              size: 15,
              color: selected ? tokens.onPrimary : tokens.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected ? tokens.onPrimary : tokens.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
