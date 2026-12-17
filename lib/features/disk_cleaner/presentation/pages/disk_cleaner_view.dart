import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/windows/win32_disk_cleaner_service.dart';
import '../cubit/cleaner_cubit.dart';
import '../cubit/cleaner_state.dart';

class DiskCleanerView extends StatelessWidget {
  const DiskCleanerView({super.key});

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
      child: BlocBuilder<CleanerCubit, CleanerState>(
        builder: (context, state) {
          final drive = state.driveStats;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // Header + Storage Bar + Actions
              Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'C: Drive Deep Cleaner & Revo Leftover Scanner',
                          style: AppTheme.display(context, fontSize: 16),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Free: ${drive.freeGb.toStringAsFixed(1)} GB of ${drive.totalGb.toStringAsFixed(1)} GB  •  Selected Reclaimable: ${state.selectedReclaimableMb.toStringAsFixed(1)} MB',
                          style: AppTheme.mono(
                            context,
                            fontSize: 12,
                            color: tokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: state.isScanning
                        ? null
                        : () => context.read<CleanerCubit>().scanDrive(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: tokens.primary,
                      side: BorderSide(color: tokens.primary, width: 1),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                    icon: const Icon(Icons.radar_rounded, size: 16),
                    label: Text(
                      state.isScanning ? 'Scanning C:...' : 'Scan C: Drive',
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: (state.isCleaning ||
                            state.selectedReclaimableBytes == 0)
                        ? null
                        : () => context.read<CleanerCubit>().cleanSelected(),
                    style: FilledButton.styleFrom(
                      backgroundColor: tokens.primary,
                      foregroundColor: tokens.onPrimary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    icon: const Icon(Icons.delete_sweep_outlined, size: 17),
                    label: Text(
                      state.isCleaning
                          ? 'Cleaning...'
                          : 'Clean Selected (${state.selectedReclaimableMb.toStringAsFixed(1)} MB)',
                    ),
                  ),
                ],
              ),
              if (state.showReportBanner && state.lastReport != null) ...<Widget>[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: tokens.successSubtle,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: tokens.success, width: 1),
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          'Cleanup Complete: Reclaimed ${state.lastReport!.reclaimedMb.toStringAsFixed(1)} MB (${state.lastReport!.deletedFilesCount} files deleted, ${state.lastReport!.skippedLockedCount} locked files safely skipped).',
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
                        constraints: const BoxConstraints(
                          minWidth: 24,
                          minHeight: 24,
                        ),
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
              const SizedBox(height: 14),
              Expanded(
                child: state.isScanning
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            CircularProgressIndicator(color: tokens.primary),
                            const SizedBox(height: 10),
                            Text(
                              'Scanning Temp, Prefetch, Browser Caches & Orphaned AppData...',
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
                              header:
                                  'SYSTEM & BROWSER JUNK (${state.systemJunkTargets.length})',
                              items: state.systemJunkTargets,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: _TargetCategoryColumn(
                              header:
                                  'ORPHANED APPDATA / PROGRAMDATA LEFTOVERS (${state.leftoverTargets.length})',
                              items: state.leftoverTargets,
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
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
                    'Click "Scan C: Drive" to analyze.',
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
                                        isSafe ? 'SAFE' : 'MODERATE',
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
                                  '${item.subtitle} • ${item.fileCount} files',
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
                            '${item.sizeMb.toStringAsFixed(1)} MB',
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
