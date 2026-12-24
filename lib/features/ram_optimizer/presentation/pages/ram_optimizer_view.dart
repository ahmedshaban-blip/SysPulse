import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/l10n/app_strings_context.dart';
import '../../../../core/l10n/l10n_fill.dart';
import '../l10n/optimizer_strings.dart';
import '../../../../core/windows/win32_power_plan_service.dart';
import '../../../process_manager/presentation/cubit/process_cubit.dart';
import '../cubit/optimizer_cubit.dart';
import '../cubit/optimizer_state.dart';

class RamOptimizerView extends StatelessWidget {
  const RamOptimizerView({super.key});

  @override
  Widget build(BuildContext context) {
    final OptimizerStrings strings = OptimizerStrings.of(languageOf(context));
    context.read<OptimizerCubit>().setStrings(strings);
    final tokens = context.quvlox;

    return BlocBuilder<OptimizerCubit, OptimizerState>(
      builder: (context, state) {
        final mem = state.memoryStats;

        return SingleChildScrollView(
          child: Column(
            children: <Widget>[
              // Row 1: Live RAM & CPU Telemetry Area Charts
              SizedBox(
                height: 210,
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: _TelemetryChartCard(
                        title: strings.memTitle,
                        headlineValue:
                            '${mem.usedPercent.toStringAsFixed(1)}%  (${mem.usedGb.toStringAsFixed(2)} / ${mem.totalGb.toStringAsFixed(2)} GB)',
                        subtitle: fillTemplate(
                            strings.memSubtitle, <String, String>{
                          'gb': mem.availableGb.toStringAsFixed(2)
                        }),
                        series: state.ramHistory,
                        strokeColor: tokens.chart1,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _TelemetryChartCard(
                        title: strings.cpuTitle,
                        headlineValue:
                            '${state.cpuPercent.toStringAsFixed(1)}%',
                        subtitle: strings.cpuSubtitle,
                        series: state.cpuHistory,
                        strokeColor: tokens.chart1,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Row 2: One-Click EmptyWorkingSet Purge + RAM Auto-Clean Guard
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Expanded(
                      child: _RamPurgeCard(state: state),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _RamAutoCleanCard(state: state),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Row 3: CPU Spike Auto-Throttle (ProBalance) + Windows Power Plan Switcher
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Expanded(
                      flex: 6,
                      child: _CpuSpikeGuardCard(state: state),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      flex: 5,
                      child: _PowerPlanSwitcherCard(state: state),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RamPurgeCard extends StatelessWidget {
  const _RamPurgeCard({required this.state});
  final OptimizerState state;

  @override
  Widget build(BuildContext context) {
    final OptimizerStrings strings = OptimizerStrings.of(languageOf(context));
    final tokens = context.quvlox;

    return Container(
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
            strings.purgeTitle,
            style: AppTheme.display(context, fontSize: 15),
          ),
          const SizedBox(height: 6),
          Text(
            strings.purgeSubtitle,
            style: TextStyle(fontSize: 12, color: tokens.textSecondary),
          ),
          const Spacer(),
          const SizedBox(height: 12),
          if (state.showPurgeBanner && state.lastPurgeResult != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: tokens.successSubtle,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: tokens.success, width: 1),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      fillTemplate(strings.reclaimed, <String, String>{
                        'mb': state.lastPurgeResult!.freedMb.toStringAsFixed(1),
                        'before': state.lastPurgeResult!.beforeUsedPercent
                            .toStringAsFixed(1),
                        'after': state.lastPurgeResult!.afterUsedPercent
                            .toStringAsFixed(1)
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
                        const BoxConstraints(minWidth: 22, minHeight: 22),
                    onPressed: () =>
                        context.read<OptimizerCubit>().dismissPurgeBanner(),
                    icon: Icon(
                      Icons.close_rounded,
                      size: 15,
                      color: tokens.success,
                    ),
                  ),
                ],
              ),
            ),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: state.isPurging
                  ? null
                  : () => context.read<OptimizerCubit>().purgeRamNow(),
              style: FilledButton.styleFrom(
                backgroundColor: tokens.primary,
                foregroundColor: tokens.onPrimary,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              icon: const Icon(Icons.bolt_rounded, size: 18),
              label: Text(
                state.isPurging ? strings.trimming : strings.purgeNow,
                style:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RamAutoCleanCard extends StatelessWidget {
  const _RamAutoCleanCard({required this.state});
  final OptimizerState state;

  @override
  Widget build(BuildContext context) {
    final OptimizerStrings strings = OptimizerStrings.of(languageOf(context));
    final tokens = context.quvlox;

    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tokens.borderSubtle, width: 1),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                strings.autoCleanTitle,
                style: AppTheme.display(context, fontSize: 15),
              ),
              const Spacer(),
              Switch(
                value: state.autoCleanEnabled,
                activeThumbColor: tokens.primary,
                onChanged: (val) =>
                    context.read<OptimizerCubit>().setAutoCleanEnabled(val),
              ),
            ],
          ),
          Text(
            fillTemplate(strings.autoCleanNote, <String, String>{
              'percent': '${state.autoCleanThresholdPercent}',
              'seconds': '${state.autoCleanSustainedSeconds}'
            }),
            style: TextStyle(fontSize: 12, color: tokens.textSecondary),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Text(
                strings.ramThreshold,
                style: TextStyle(fontSize: 12, color: tokens.textPrimary),
              ),
              Expanded(
                child: Slider(
                  value: state.autoCleanThresholdPercent.toDouble(),
                  min: 50,
                  max: 95,
                  divisions: 9,
                  activeColor: tokens.primary,
                  onChanged: (v) => context
                      .read<OptimizerCubit>()
                      .setAutoCleanThreshold(v.round()),
                ),
              ),
              Text(
                '${state.autoCleanThresholdPercent}%',
                style: AppTheme.mono(
                  context,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Row(
            children: <Widget>[
              Text(
                strings.sustained,
                style: TextStyle(fontSize: 12, color: tokens.textPrimary),
              ),
              Expanded(
                child: Slider(
                  value: state.autoCleanSustainedSeconds.toDouble(),
                  min: 5,
                  max: 60,
                  divisions: 11,
                  activeColor: tokens.primary,
                  onChanged: (v) => context
                      .read<OptimizerCubit>()
                      .setAutoCleanSustainedSeconds(v.round()),
                ),
              ),
              Text(
                '${state.autoCleanSustainedSeconds}s',
                style: AppTheme.mono(
                  context,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CpuSpikeGuardCard extends StatelessWidget {
  const _CpuSpikeGuardCard({required this.state});
  final OptimizerState state;

  @override
  Widget build(BuildContext context) {
    final OptimizerStrings strings = OptimizerStrings.of(languageOf(context));
    final tokens = context.quvlox;

    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tokens.borderSubtle, width: 1),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.speed_rounded, size: 17, color: tokens.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  strings.spikeTitle,
                  style: AppTheme.display(context, fontSize: 15),
                ),
              ),
              Switch(
                value: state.cpuGuardEnabled,
                activeThumbColor: tokens.primary,
                onChanged: (val) =>
                    context.read<OptimizerCubit>().setCpuGuardEnabled(val),
              ),
            ],
          ),
          Text(
            fillTemplate(strings.spikeNote, <String, String>{
              'percent': '${state.cpuSpikeThresholdPercent}',
              'seconds': '${state.cpuSpikeSustainedSeconds}'
            }),
            style: TextStyle(fontSize: 12, color: tokens.textSecondary),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Text(
                strings.spikePercent,
                style: TextStyle(fontSize: 12, color: tokens.textPrimary),
              ),
              Expanded(
                child: Slider(
                  value: state.cpuSpikeThresholdPercent.toDouble(),
                  min: 15,
                  max: 80,
                  divisions: 13,
                  activeColor: tokens.primary,
                  onChanged: (v) => context
                      .read<OptimizerCubit>()
                      .setCpuSpikeThreshold(v.round()),
                ),
              ),
              Text(
                '${state.cpuSpikeThresholdPercent}%',
                style: AppTheme.mono(
                  context,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Row(
            children: <Widget>[
              Text(
                strings.duration,
                style: TextStyle(fontSize: 12, color: tokens.textPrimary),
              ),
              Expanded(
                child: Slider(
                  value: state.cpuSpikeSustainedSeconds.toDouble(),
                  min: 5,
                  max: 60,
                  divisions: 11,
                  activeColor: tokens.primary,
                  onChanged: (v) => context
                      .read<OptimizerCubit>()
                      .setCpuSpikeSustainedSeconds(v.round()),
                ),
              ),
              Text(
                '${state.cpuSpikeSustainedSeconds}s',
                style: AppTheme.mono(
                  context,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: <Widget>[
              FilterChip(
                label: Text(strings.backgroundOnly),
                selected: state.cpuGuardBackgroundOnly,
                onSelected: (v) =>
                    context.read<OptimizerCubit>().setCpuGuardBackgroundOnly(v),
              ),
              ChoiceChip(
                label: Text(strings.ecoIdle),
                selected: state.cpuGuardUseEcoQos,
                onSelected: (_) =>
                    context.read<OptimizerCubit>().setCpuGuardUseEcoQos(true),
              ),
              ChoiceChip(
                label: Text(strings.belowNormal),
                selected: !state.cpuGuardUseEcoQos,
                onSelected: (_) =>
                    context.read<OptimizerCubit>().setCpuGuardUseEcoQos(false),
              ),
              OutlinedButton(
                onPressed: () =>
                    context.read<ProcessCubit>().restoreAllThrottled(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: tokens.primary,
                  side: BorderSide(color: tokens.borderSubtle, width: 1),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                ),
                child: Text(
                  strings.restoreAll,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            height: 76,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: tokens.surfaceSubtle,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: tokens.borderSubtle, width: 1),
            ),
            child: state.cpuGuardLogs.isEmpty
                ? Center(
                    child: Text(
                      state.cpuGuardEnabled
                          ? strings.watching
                          : strings.spikeGuardHint,
                      style: AppTheme.mono(
                        context,
                        fontSize: 11,
                        color: tokens.textSecondary,
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: state.cpuGuardLogs.length,
                    itemBuilder: (context, i) {
                      final log = state.cpuGuardLogs[i];
                      final ts =
                          '${log.timestamp.hour.toString().padLeft(2, '0')}:${log.timestamp.minute.toString().padLeft(2, '0')}:${log.timestamp.second.toString().padLeft(2, '0')}';
                      return Text(
                        fillTemplate(strings.logLine, <String, String>{
                          'time': ts,
                          'app': log.executableName,
                          'cpu': log.cpuPercent.toStringAsFixed(1),
                          'mode': log.modeLabel,
                        }),
                        style: AppTheme.mono(
                          context,
                          fontSize: 11,
                          color: tokens.success,
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _PowerPlanSwitcherCard extends StatelessWidget {
  const _PowerPlanSwitcherCard({required this.state});
  final OptimizerState state;

  @override
  Widget build(BuildContext context) {
    final OptimizerStrings strings = OptimizerStrings.of(languageOf(context));
    final tokens = context.quvlox;
    final activePlan = state.activePowerPlan;

    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tokens.borderSubtle, width: 1),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.power_settings_new_rounded,
                  size: 17, color: tokens.primary),
              const SizedBox(width: 8),
              Text(
                strings.planTitle,
                style: AppTheme.display(context, fontSize: 15),
              ),
              const Spacer(),
              IconButton(
                tooltip: strings.refreshPlans,
                visualDensity: VisualDensity.compact,
                onPressed: () =>
                    context.read<OptimizerCubit>().refreshPowerPlans(),
                icon: const Icon(Icons.refresh_rounded, size: 17),
              ),
            ],
          ),
          Text(
            fillTemplate(strings.activeScheme, <String, String>{
              'name': activePlan?.name ?? strings.detecting
            }),
            style: AppTheme.mono(
              context,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: tokens.primary,
            ),
          ),
          const SizedBox(height: 10),
          // 3 Quick Presets: Quiet / Balanced / High Performance
          Row(
            children: <Widget>[
              Expanded(
                child: _PowerPresetButton(
                  icon: Icons.eco_outlined,
                  label: strings.quietPreset,
                  isSelected: activePlan?.category == PowerPlanCategory.quiet,
                  onTap: state.isSwitchingPowerPlan
                      ? null
                      : () => context
                          .read<OptimizerCubit>()
                          .activatePowerPreset(PowerPlanCategory.quiet),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _PowerPresetButton(
                  icon: Icons.balance_rounded,
                  label: strings.balanced,
                  isSelected:
                      activePlan?.category == PowerPlanCategory.balanced,
                  onTap: state.isSwitchingPowerPlan
                      ? null
                      : () => context
                          .read<OptimizerCubit>()
                          .activatePowerPreset(PowerPlanCategory.balanced),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _PowerPresetButton(
                  icon: Icons.rocket_launch_outlined,
                  label: strings.highPerf,
                  isSelected:
                      activePlan?.category == PowerPlanCategory.highPerformance,
                  onTap: state.isSwitchingPowerPlan
                      ? null
                      : () =>
                          context.read<OptimizerCubit>().activatePowerPreset(
                                PowerPlanCategory.highPerformance,
                              ),
                ),
              ),
            ],
          ),
          if (state.powerPlanBannerMessage != null) ...<Widget>[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: tokens.infoSubtle,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: tokens.info, width: 1),
              ),
              child: Text(
                state.powerPlanBannerMessage!,
                style: AppTheme.mono(
                  context,
                  fontSize: 11,
                  color: tokens.info,
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            fillTemplate(strings.schemes,
                <String, String>{'n': '${state.powerPlans.length}'}),
            style: AppTheme.mono(
              context,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: tokens.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          ...state.powerPlans.take(4).map((plan) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: InkWell(
                onTap: () => context
                    .read<OptimizerCubit>()
                    .switchPowerPlan(plan.guid, displayName: plan.name),
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: plan.isActive
                        ? tokens.surfaceElevated
                        : tokens.surfaceSubtle,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color:
                          plan.isActive ? tokens.primary : tokens.borderSubtle,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        plan.isActive
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        size: 14,
                        color: plan.isActive
                            ? tokens.primary
                            : tokens.textSecondary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          plan.name,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: plan.isActive
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                      if (plan.isActive)
                        Text(
                          strings.active,
                          style: AppTheme.mono(
                            context,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: tokens.primary,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _PowerPresetButton extends StatelessWidget {
  const _PowerPresetButton({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.quvlox;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? tokens.primary : tokens.surfaceSubtle,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? tokens.primary : tokens.borderSubtle,
            width: 1,
          ),
        ),
        child: Column(
          children: <Widget>[
            Icon(
              icon,
              size: 16,
              color: isSelected ? tokens.onPrimary : tokens.textSecondary,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: isSelected ? tokens.onPrimary : tokens.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TelemetryChartCard extends StatelessWidget {
  const _TelemetryChartCard({
    required this.title,
    required this.headlineValue,
    required this.subtitle,
    required this.series,
    required this.strokeColor,
  });

  final String title;
  final String headlineValue;
  final String subtitle;
  final List<double> series;
  final Color strokeColor;

  @override
  Widget build(BuildContext context) {
    final tokens = context.quvlox;

    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tokens.borderSubtle, width: 1),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: tokens.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            headlineValue,
            style: AppTheme.mono(
              context,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            subtitle,
            style: TextStyle(fontSize: 11, color: tokens.textSecondary),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: tokens.surfaceSubtle,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: tokens.borderSubtle, width: 1),
              ),
              padding: const EdgeInsets.all(6),
              child: CustomPaint(
                painter: _QuvloxAreaChartPainter(
                  points: series,
                  strokeColor: strokeColor,
                  gridColor: tokens.borderSubtle,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuvloxAreaChartPainter extends CustomPainter {
  _QuvloxAreaChartPainter({
    required this.points,
    required this.strokeColor,
    required this.gridColor,
  });

  final List<double> points;
  final Color strokeColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    for (int i = 1; i <= 3; i++) {
      final y = (size.height / 4) * i;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    if (points.length < 2) return;

    final path = Path();
    final stepX = size.width / (points.length - 1);

    for (int i = 0; i < points.length; i++) {
      final normalized = (points[i].clamp(0.0, 100.0)) / 100.0;
      final x = i * stepX;
      final y = size.height - (normalized * size.height);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    final fillPath = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = QuvloxTokens.heroAndChartGradient.createShader(
        Rect.fromLTWH(0, 0, size.width, size.height),
      );

    canvas.saveLayer(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = strokeColor.withValues(alpha: 0.28),
    );
    canvas.drawPath(fillPath, fillPaint);
    canvas.restore();

    final linePaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    canvas.drawPath(path, linePaint);
  }

  @override
  bool shouldRepaint(covariant _QuvloxAreaChartPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.strokeColor != strokeColor;
  }
}
