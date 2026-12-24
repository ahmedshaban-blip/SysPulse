import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/app_strings_context.dart';
import '../../../../core/l10n/l10n_fill.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../../app_blocker/presentation/cubit/blocker_cubit.dart';
import '../../../app_blocker/presentation/cubit/blocker_state.dart';
import '../../../process_manager/presentation/cubit/process_cubit.dart';
import '../../../process_manager/presentation/cubit/process_state.dart';
import '../../../ram_optimizer/presentation/cubit/optimizer_cubit.dart';
import '../../../ram_optimizer/presentation/cubit/optimizer_state.dart';

/// Hero System Health Summary Card.
/// Uses `QuvloxTokens.heroAndChartGradient` (`linear-gradient(135deg, #0F4C5C 0%, #16A37F 100%)`)
/// in strict compliance with `@quvlox_studio` visual hierarchy guardrails.
class HeroSystemHealthCard extends StatelessWidget {
  const HeroSystemHealthCard({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.quvlox;

    return BlocBuilder<OptimizerCubit, OptimizerState>(
      builder: (context, optState) {
        return BlocBuilder<ProcessCubit, ProcessState>(
          builder: (context, procState) {
            return BlocBuilder<BlockerCubit, BlockerState>(
              builder: (context, blockState) {
                final ramPct = optState.memoryStats.usedPercent;
                final cpuPct = optState.cpuPercent;
                final healthScore = (100 - (ramPct * 0.55 + cpuPct * 0.45))
                    .clamp(12, 99)
                    .round();

                return Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: QuvloxTokens.heroAndChartGradient,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: tokens.onPrimary.withValues(
                                      alpha: 0.16,
                                    ),
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: Text(
                                    fillTemplate(
                                      context.appStrings.systemHealthIndex,
                                      <String, String>{
                                        'score': '$healthScore',
                                      },
                                    ),
                                    style: AppTheme.mono(
                                      context,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: tokens.onPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  blockState.isWatchdogEnabled
                                      ? fillTemplate(
                                          context
                                              .appStrings.watchdogActiveBadge,
                                          <String, String>{
                                            'n': '${blockState.rules.length}',
                                          },
                                        )
                                      : context.appStrings.watchdogPausedBadge,
                                  style: AppTheme.mono(
                                    context,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: tokens.onPrimary.withValues(
                                      alpha: 0.85,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              fillTemplate(
                                context.appStrings.groupedAppsSummary,
                                <String, String>{
                                  'apps': '${procState.allApps.length}',
                                  'background':
                                      '${procState.backgroundAppCount}',
                                },
                              ),
                              style: AppTheme.display(
                                context,
                                fontSize: 18,
                                color: tokens.onPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              optState.lastPurgeResult != null
                                  ? fillTemplate(
                                      context.appStrings.lastPurge,
                                      <String, String>{
                                          'mb': optState
                                              .lastPurgeResult!.freedMb
                                              .toStringAsFixed(1),
                                          'n':
                                              '${optState.lastPurgeResult!.trimmedProcessCount}',
                                        })
                                  : context.appStrings.purgeHint,
                              style: TextStyle(
                                fontSize: 12,
                                color: tokens.onPrimary.withValues(alpha: 0.9),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      FilledButton.icon(
                        onPressed: optState.isPurging
                            ? null
                            : () =>
                                context.read<OptimizerCubit>().purgeRamNow(),
                        style: FilledButton.styleFrom(
                          backgroundColor: tokens.surfaceSubtle,
                          foregroundColor: tokens.primary,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        icon: optState.isPurging
                            ? SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: tokens.primary,
                                ),
                              )
                            : const Icon(Icons.cleaning_services_rounded,
                                size: 17),
                        label: Text(
                          optState.isPurging
                              ? context.appStrings.purgingRam
                              : context.appStrings.purgeRamNow,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}
