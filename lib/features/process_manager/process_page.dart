import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/quvlox_theme.dart';
import '../../core/models/process_group.dart';
import 'process_cubit.dart';
import 'process_widgets.dart';

class ProcessPage extends StatefulWidget {
  const ProcessPage({super.key});

  @override
  State<ProcessPage> createState() => _ProcessPageState();
}

class _ProcessPageState extends State<ProcessPage> {
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProcessCubit, ProcessState>(
      builder: (BuildContext context, ProcessState state) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _PageHead(state: state, controller: _search),
              const SizedBox(height: 12),
              ProcessHero(telemetry: state.telemetry),
              const SizedBox(height: 10),
              ActionStrip(state: state),
              const SizedBox(height: 10),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Expanded(child: ProcessTable(state: state)),
                    const SizedBox(width: 12),
                    SizedBox(width: 240, child: ProcessRail(state: state)),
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

// ---------------------------------------------------------------------------
// Page head: title, search, filters, sort. One row, 28px tall controls.
// ---------------------------------------------------------------------------

class _PageHead extends StatelessWidget {
  const _PageHead({required this.state, required this.controller});

  final ProcessState state;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final QuvloxColors c = QuvloxScope.of(context);
    final ProcessCubit cubit = context.read<ProcessCubit>();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text('Process Monitor', style: Qt.display(c, 18)),
            const SizedBox(height: 2),
            Text(
              '${state.groups.length} groups from ${state.processCount} processes · sampled 1 s ago',
              style: Qt.ui(c, 10.5, color: c.textSecondary),
            ),
          ],
        ),
        const Spacer(),
        Container(
          width: 220,
          height: 28,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: c.surfaceSubtle,
            border: Border.all(color: c.borderSubtle),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            children: <Widget>[
              QuvloxGlyph(Glyph.search, color: c.textSecondary, size: 11),
              const SizedBox(width: 7),
              Expanded(
                child: Center(
                  child: TextField(
                    controller: controller,
                    onChanged: cubit.setQuery,
                    cursorColor: c.primary,
                    cursorWidth: 1.2,
                    style: Qt.ui(c, 11),
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                      hintText: 'Filter apps or .exe',
                      hintStyle: Qt.ui(c, 11, color: c.textSecondary),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        _Chips(state: state),
        const SizedBox(width: 6),
        _SortButton(state: state),
      ],
    );
  }
}

class _Chips extends StatelessWidget {
  const _Chips({required this.state});

  final ProcessState state;

  @override
  Widget build(BuildContext context) {
    final QuvloxColors c = QuvloxScope.of(context);
    final ProcessCubit cubit = context.read<ProcessCubit>();
    return Container(
      height: 28,
      decoration: BoxDecoration(
        color: c.surfaceSubtle,
        border: Border.all(color: c.borderSubtle),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        children: <Widget>[
          _Chip(
            label: 'All ${state.groups.length}',
            selected: state.filter == GroupFilter.all,
            onTap: () => cubit.setFilter(GroupFilter.all),
          ),
          _Chip(
            label: 'Background ${state.backgroundCount}',
            selected: state.filter == GroupFilter.background,
            onTap: () => cubit.setFilter(GroupFilter.background),
          ),
          _Chip(
            label: 'Over 500 MB ${state.highRamCount}',
            selected: state.filter == GroupFilter.highRam,
            onTap: () => cubit.setFilter(GroupFilter.highRam),
            last: true,
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.selected, required this.onTap, this.last = false});

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final QuvloxColors c = QuvloxScope.of(context);
    return GestureDetector(
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? c.surfaceElevated : Colors.transparent,
            border: Border(right: BorderSide(color: last ? Colors.transparent : c.borderSubtle)),
          ),
          child: Text(
            label,
            style: Qt.ui(
              c,
              10.5,
              weight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? c.textPrimary : c.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _SortButton extends StatelessWidget {
  const _SortButton({required this.state});

  final ProcessState state;

  @override
  Widget build(BuildContext context) {
    final QuvloxColors c = QuvloxScope.of(context);
    final ProcessCubit cubit = context.read<ProcessCubit>();
    final String label = switch (state.sort) {
      GroupSort.memory => 'Memory',
      GroupSort.cpu => 'CPU',
      GroupSort.name => 'Name',
    };
    return GestureDetector(
      onTap: () => cubit.setSort(switch (state.sort) {
        GroupSort.memory => GroupSort.cpu,
        GroupSort.cpu => GroupSort.name,
        GroupSort.name => GroupSort.memory,
      }),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Container(
          height: 28,
          padding: const EdgeInsets.symmetric(horizontal: 9),
          decoration: BoxDecoration(
            color: c.surfaceSubtle,
            border: Border.all(color: c.borderSubtle),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            children: <Widget>[
              Text('Sort ', style: Qt.ui(c, 10.5, color: c.textSecondary)),
              Text(label, style: Qt.ui(c, 10.5, weight: FontWeight.w600)),
              const SizedBox(width: 3),
              Text('↓', style: Qt.ui(c, 10.5, color: c.textSecondary)),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Hero: 112px. What is wrong right now, in four numbers and one line.
// ---------------------------------------------------------------------------

class ProcessHero extends StatelessWidget {
  const ProcessHero({required this.telemetry, super.key});

  final Telemetry telemetry;

  @override
  Widget build(BuildContext context) {
    final QuvloxColors c = QuvloxScope.of(context);
    final double ram = telemetry.ramPercent;
    final double cpu = telemetry.cpuPercent;
    final int score = (100 - math.max(0, ram - 40) * 0.6 - cpu * 0.4).round().clamp(0, 100).toInt();
    final String band = score >= 75 ? 'Nominal' : (score >= 50 ? 'Strained' : 'Critical');
    const Color ink = Colors.white;
    final Color inkSoft = Colors.white.withValues(alpha: 0.76);

    return Container(
      height: 112,
      decoration: BoxDecoration(
        gradient: c.brandGradient,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 132,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 8, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text('SYSTEM HEALTH', style: Qt.micro(c, color: inkSoft, size: 8.5)),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: <Widget>[
                      Text('$score', style: Qt.display(c, 26, weight: FontWeight.w500, color: ink)),
                      const SizedBox(width: 4),
                      Text('/ 100', style: Qt.mono(c, 9.5, color: inkSoft)),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(band.toUpperCase(), style: Qt.micro(c, color: ink, size: 8)),
                  ),
                ],
              ),
            ),
          ),
          _HeroMetric(
            label: 'CPU',
            value: Fmt.pctShort(cpu),
            unit: '%',
            sub: '${Platform.numberOfProcessors} core${Platform.numberOfProcessors == 1 ? '' : 's'}',
          ),
          _HeroMetric(
            label: 'RAM',
            value: Fmt.pctShort(ram),
            unit: '%',
            sub: '${Fmt.gb(telemetry.ramUsedBytes)} / ${Fmt.gb(telemetry.ramTotalBytes)} GB',
          ),
          _HeroMetric(
            label: 'C: FREE',
            value: Fmt.gb(telemetry.diskFreeBytes),
            unit: 'GB',
            sub: 'of ${Fmt.gb(telemetry.diskTotalBytes)} GB',
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 10, 14, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      _Legend(color: ink, label: 'CPU ${Fmt.pctShort(cpu)}%'),
                      const SizedBox(width: 10),
                      _Legend(color: ink.withValues(alpha: 0.55), label: 'RAM ${Fmt.pctShort(ram)}%'),
                      const Spacer(),
                      Text('60 s · 0-100 %', style: Qt.mono(c, 8.5, color: inkSoft)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Expanded(
                    child: CustomPaint(
                      painter: _ChartPainter(
                        cpu: telemetry.cpuHistory,
                        ram: telemetry.ramHistory,
                        line: ink,
                        fill: c.brandStart,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({required this.label, required this.value, required this.unit, required this.sub});

  final String label;
  final String value;
  final String unit;
  final String sub;

  @override
  Widget build(BuildContext context) {
    final QuvloxColors c = QuvloxScope.of(context);
    const Color ink = Colors.white;
    return Container(
      width: 124,
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: ink.withValues(alpha: 0.22))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Text(label, style: Qt.micro(c, color: ink.withValues(alpha: 0.78), size: 8.5)),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Text(value, style: Qt.mono(c, 17, weight: FontWeight.w600, color: ink)),
              const SizedBox(width: 2),
              Text(unit, style: Qt.mono(c, 9.5, color: ink.withValues(alpha: 0.8))),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Qt.mono(c, 8.5, color: ink.withValues(alpha: 0.74)),
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final QuvloxColors c = QuvloxScope.of(context);
    return Row(
      children: <Widget>[
        Container(width: 7, height: 2, color: color),
        const SizedBox(width: 4),
        Text(label, style: Qt.mono(c, 8.5, color: Colors.white)),
      ],
    );
  }
}

class _ChartPainter extends CustomPainter {
  const _ChartPainter({required this.cpu, required this.ram, required this.line, required this.fill});

  final List<double> cpu;
  final List<double> ram;
  final Color line;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint grid = Paint()
      ..color = const Color(0x29FFFFFF)
      ..strokeWidth = 1;
    for (final double y in <double>[0.2, 0.55, 0.9]) {
      canvas.drawLine(Offset(0, size.height * y), Offset(size.width, size.height * y), grid);
    }
    if (cpu.length < 2) return;

    Path build(List<double> values) {
      final Path p = Path();
      final double step = size.width / (values.length - 1);
      for (int i = 0; i < values.length; i++) {
        final double x = i * step;
        final double y = size.height - (values[i].clamp(0, 100) / 100) * size.height;
        if (i == 0) {
          p.moveTo(x, y);
        } else {
          p.lineTo(x, y);
        }
      }
      return p;
    }

    final Path cpuPath = build(cpu);
    final Path area = Path.from(cpuPath)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[fill.withValues(alpha: 0.72), fill.withValues(alpha: 0.05)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );
    canvas.drawLine(
      Offset(0, size.height - 0.5),
      Offset(size.width, size.height - 0.5),
      Paint()
        ..color = const Color(0x33FFFFFF)
        ..strokeWidth = 1,
    );
    canvas.drawPath(
      cpuPath,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeJoin = StrokeJoin.round,
    );

    final Paint dash = Paint()
      ..color = line.withValues(alpha: 0.5)
      ..strokeWidth = 1.1
      ..style = PaintingStyle.stroke;
    for (final metric in build(ram).computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final double next = math.min(distance + 3, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), dash);
        distance = next + 3;
      }
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) => old.cpu != cpu || old.ram != ram;
}

// ---------------------------------------------------------------------------
// Action strip: the one thing to do right now, above the table, so the common
// task never needs a scroll.
// ---------------------------------------------------------------------------

class ActionStrip extends StatelessWidget {
  const ActionStrip({required this.state, super.key});

  final ProcessState state;

  @override
  Widget build(BuildContext context) {
    final QuvloxColors c = QuvloxScope.of(context);
    final AppGroup? found = state.largestBackground;
    // Never offer a kill for something the whitelist protects, whatever the
    // engine reported.
    final AppGroup? target = (found != null && isLockedGroup(found)) ? null : found;
    final bool pressure = state.memoryPressure;
    final String label = pressure ? 'MEMORY PRESSURE · START HERE' : 'LARGEST BACKGROUND APP';

    return Container(
      height: 42,
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.borderSubtle),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        children: <Widget>[
          if (pressure) Container(width: 2, height: 42, color: c.accent),
          const SizedBox(width: 12),
          QuvloxGlyph(pressure ? Glyph.kill : Glyph.chip, color: pressure ? c.accent : c.textSecondary, size: 12),
          const SizedBox(width: 9),
          Text(label, style: Qt.micro(c, color: pressure ? c.accent : c.textSecondary, size: 8.5)),
          const SizedBox(width: 10),
          if (target == null)
            Text('Nothing running in the background right now.', style: Qt.ui(c, 11, color: c.textSecondary))
          else ...<Widget>[
            Text(target.name, style: Qt.ui(c, 12, weight: FontWeight.w600)),
            const SizedBox(width: 8),
            Text(
              '${target.processCount} procs · ${Fmt.mb(target.workingSetBytes)} MB · ${Fmt.pct(target.cpuPercent)} % CPU',
              style: Qt.mono(c, 9.5, color: c.textSecondary),
            ),
          ],
          const Spacer(),
          if (target != null) ...<Widget>[
            KillButton(group: target, dense: true),
            const SizedBox(width: 12),
          ] else
            const SizedBox(width: 12),
        ],
      ),
    );
  }
}
