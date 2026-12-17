import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../cubit/optimizer_cubit.dart';
import '../cubit/optimizer_state.dart';

class RamOptimizerView extends StatelessWidget {
  const RamOptimizerView({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.quvlox;

    return BlocBuilder<OptimizerCubit, OptimizerState>(
      builder: (context, state) {
        final mem = state.memoryStats;

        return Column(
          children: <Widget>[
            // Top Row: Live RAM & CPU Telemetry Area Charts
            Expanded(
              flex: 5,
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: _TelemetryChartCard(
                      title: 'Physical Memory Utilization',
                      headlineValue:
                          '${mem.usedPercent.toStringAsFixed(1)}%  (${mem.usedGb.toStringAsFixed(2)} / ${mem.totalGb.toStringAsFixed(2)} GB)',
                      subtitle:
                          'Available Standby + Free: ${mem.availableGb.toStringAsFixed(2)} GB',
                      series: state.ramHistory,
                      strokeColor: tokens.chart1,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _TelemetryChartCard(
                      title: 'Total CPU Load',
                      headlineValue: '${state.cpuPercent.toStringAsFixed(1)}%',
                      subtitle: 'Real-time kernel + user delta telemetry',
                      series: state.cpuHistory,
                      strokeColor: tokens.chart1,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Bottom Row: One-Click EmptyWorkingSet Purge + Auto-Clean Threshold Rule
            Expanded(
              flex: 4,
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: tokens.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: tokens.borderSubtle,
                          width: 1,
                        ),
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Win32 Working-Set Memory Purge',
                            style: AppTheme.display(context, fontSize: 16),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Invokes psapi.dll EmptyWorkingSet across non-whitelisted user processes to release bloated standby pages safely.',
                            style: TextStyle(
                              fontSize: 12,
                              color: tokens.textSecondary,
                            ),
                          ),
                          const Spacer(),
                          if (state.showPurgeBanner &&
                              state.lastPurgeResult != null)
                            Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: tokens.successSubtle,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: tokens.success,
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Text(
                                      'Reclaimed ${state.lastPurgeResult!.freedMb.toStringAsFixed(1)} MB (${state.lastPurgeResult!.beforeUsedPercent.toStringAsFixed(1)}% -> ${state.lastPurgeResult!.afterUsedPercent.toStringAsFixed(1)}%) across ${state.lastPurgeResult!.trimmedProcessCount} processes.',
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
                                    onPressed: () => context
                                        .read<OptimizerCubit>()
                                        .dismissPurgeBanner(),
                                    icon: Icon(
                                      Icons.close_rounded,
                                      size: 16,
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
                                  : () => context
                                      .read<OptimizerCubit>()
                                      .purgeRamNow(),
                              style: FilledButton.styleFrom(
                                backgroundColor: tokens.primary,
                                foregroundColor: tokens.onPrimary,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              icon: const Icon(Icons.bolt_rounded, size: 18),
                              label: Text(
                                state.isPurging
                                    ? 'Trimming Working Sets...'
                                    : 'Purge RAM Now',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: tokens.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: tokens.borderSubtle,
                          width: 1,
                        ),
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Text(
                                'Auto-Clean Threshold Guard',
                                style: AppTheme.display(context, fontSize: 16),
                              ),
                              const Spacer(),
                              Switch(
                                value: state.autoCleanEnabled,
                                activeThumbColor: tokens.primary,
                                onChanged: (val) => context
                                    .read<OptimizerCubit>()
                                    .setAutoCleanEnabled(val),
                              ),
                            ],
                          ),
                          Text(
                            'Automatically purge RAM when usage exceeds ${state.autoCleanThresholdPercent}% for more than ${state.autoCleanSustainedSeconds} seconds.',
                            style: TextStyle(
                              fontSize: 12,
                              color: tokens.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: <Widget>[
                              Text(
                                'RAM Threshold:',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: tokens.textPrimary,
                                ),
                              ),
                              Expanded(
                                child: Slider(
                                  value: state.autoCleanThresholdPercent
                                      .toDouble(),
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
                                'Sustained Duration:',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: tokens.textPrimary,
                                ),
                              ),
                              Expanded(
                                child: Slider(
                                  value: state.autoCleanSustainedSeconds
                                      .toDouble(),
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
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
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
      padding: const EdgeInsets.all(16),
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
          const SizedBox(height: 4),
          Text(
            headlineValue,
            style: AppTheme.mono(
              context,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            subtitle,
            style: TextStyle(fontSize: 11, color: tokens.textSecondary),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: tokens.surfaceSubtle,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: tokens.borderSubtle, width: 1),
              ),
              padding: const EdgeInsets.all(8),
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
