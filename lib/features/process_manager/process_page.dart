import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/quvlox_theme.dart';
import '../../core/models/process_group.dart';
import 'process_cubit.dart';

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
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _PageHead(state: state, controller: _search),
              const SizedBox(height: 14),
              _HealthHero(telemetry: state.telemetry),
              const SizedBox(height: 14),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Expanded(child: _GroupTable(state: state)),
                    const SizedBox(width: 14),
                    SizedBox(width: 268, child: _SideRail(state: state)),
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
// Page head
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
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Process Monitor', style: Qt.display(c, 21)),
            const SizedBox(height: 3),
            Text(
              'Grouped by executable · ${state.groups.length} groups from ${state.processCount} processes · sampled 1 s ago',
              style: Qt.ui(c, 11, color: c.textSecondary),
            ),
          ],
        ),
        const Spacer(),
        Container(
          width: 250,
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: 9),
          decoration: BoxDecoration(
            color: c.surfaceSubtle,
            border: Border.all(color: c.borderSubtle),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            children: <Widget>[
              QuvloxGlyph(Glyph.search, color: c.textSecondary, size: 12),
              const SizedBox(width: 8),
              Expanded(
                child: Center(
                  child: TextField(
                    controller: controller,
                    onChanged: cubit.setQuery,
                    cursorColor: c.primary,
                    cursorWidth: 1.2,
                    style: Qt.ui(c, 11.5),
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                      hintText: 'Filter apps or .exe',
                      hintStyle: Qt.ui(c, 11.5, color: c.textSecondary),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _Chips(state: state),
        const SizedBox(width: 8),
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
      height: 30,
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
            label: 'High RAM ${state.highRamCount}',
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
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? c.surfaceElevated : Colors.transparent,
            border: Border(right: BorderSide(color: last ? Colors.transparent : c.borderSubtle)),
          ),
          child: Text(
            label,
            style: Qt.ui(c, 11, weight: selected ? FontWeight.w600 : FontWeight.w500, color: selected ? c.textPrimary : c.textSecondary),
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
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: c.surfaceSubtle,
            border: Border.all(color: c.borderSubtle),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            children: <Widget>[
              Text('Sort ', style: Qt.ui(c, 11, color: c.textSecondary)),
              Text(label, style: Qt.ui(c, 11, weight: FontWeight.w600)),
              const SizedBox(width: 4),
              Text('↓', style: Qt.ui(c, 11, color: c.textSecondary)),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Hero
// ---------------------------------------------------------------------------

class _HealthHero extends StatelessWidget {
  const _HealthHero({required this.telemetry});

  final Telemetry telemetry;

  @override
  Widget build(BuildContext context) {
    final QuvloxColors c = QuvloxScope.of(context);
    final double ram = telemetry.ramPercent;
    final double cpu = telemetry.cpuPercent;
    final int score = (100 - math.max(0, ram - 40) * 0.6 - cpu * 0.4).round().clamp(0, 100).toInt();
    final String band = score >= 75 ? 'Nominal' : (score >= 50 ? 'Strained' : 'Critical');
    const Color onHero = Colors.white;
    final Color onHeroSoft = Colors.white.withValues(alpha: 0.76);

    return Container(
      height: 152,
      decoration: BoxDecoration(
        gradient: c.brandGradient,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 172,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 10, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text('SYSTEM HEALTH', style: Qt.micro(c, color: onHeroSoft, size: 9)),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: <Widget>[
                      Text('$score', style: Qt.display(c, 40, weight: FontWeight.w500, color: onHero)),
                      const SizedBox(width: 6),
                      Text('/ 100', style: Qt.mono(c, 11, color: onHeroSoft)),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(band.toUpperCase(), style: Qt.micro(c, color: onHero, size: 9)),
                  ),
                ],
              ),
            ),
          ),
          _HeroMetric(
            label: 'CPU',
            value: Fmt.pctShort(cpu),
            unit: '%',
            sub: '${Platform.numberOfProcessors} logical core${Platform.numberOfProcessors == 1 ? '' : 's'}',
          ),
          _HeroMetric(
            label: 'RAM',
            value: Fmt.pctShort(ram),
            unit: '%',
            sub: '${Fmt.gb(telemetry.ramUsedBytes)} / ${Fmt.gb(telemetry.ramTotalBytes)} GB used',
          ),
          _HeroMetric(
            label: 'C: free',
            value: Fmt.gb(telemetry.diskFreeBytes),
            unit: 'GB',
            sub: 'of ${Fmt.gb(telemetry.diskTotalBytes)} GB · ${Fmt.pctShort(telemetry.diskFreePercent)}% free',
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 12, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      _LegendDot(color: onHero, label: 'CPU ${Fmt.pctShort(cpu)}%'),
                      const SizedBox(width: 12),
                      _LegendDot(color: onHero.withValues(alpha: 0.55), label: 'RAM ${Fmt.pctShort(ram)}%'),
                      const SizedBox(width: 12),
                      Text('last 60 s · scale 0-100 %', style: Qt.mono(c, 9.5, color: onHeroSoft)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Expanded(
                    child: CustomPaint(
                      painter: _ChartPainter(
                        cpu: telemetry.cpuHistory,
                        ram: telemetry.ramHistory,
                        line: onHero,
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
    const Color onHero = Colors.white;
    return Container(
      width: 162,
      padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: onHero.withValues(alpha: 0.22))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Text(label.toUpperCase(), style: Qt.micro(c, color: onHero.withValues(alpha: 0.78), size: 9)),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Text(value, style: Qt.mono(c, 19, weight: FontWeight.w600, color: onHero)),
              const SizedBox(width: 2),
              Text(unit, style: Qt.mono(c, 11, color: onHero.withValues(alpha: 0.8))),
            ],
          ),
          const SizedBox(height: 6),
          Text(sub, style: Qt.mono(c, 9.5, color: onHero.withValues(alpha: 0.74))),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final QuvloxColors c = QuvloxScope.of(context);
    return Row(
      children: <Widget>[
        Container(width: 8, height: 2, color: color),
        const SizedBox(width: 5),
        Text(label, style: Qt.mono(c, 9.5, color: Colors.white)),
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
    for (final double y in <double>[0.18, 0.5, 0.82]) {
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
          colors: <Color>[fill.withValues(alpha: 0.55), fill.withValues(alpha: 0.0)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );
    canvas.drawPath(
      cpuPath,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeJoin = StrokeJoin.round,
    );

    // RAM as a dashed line: draw short segments along the path.
    final Path ramPath = build(ram);
    final Paint dash = Paint()
      ..color = line.withValues(alpha: 0.55)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    for (final metric in ramPath.computeMetrics()) {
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
// Table
// ---------------------------------------------------------------------------

class _GroupTable extends StatelessWidget {
  const _GroupTable({required this.state});

  final ProcessState state;

  @override
  Widget build(BuildContext context) {
    final QuvloxColors c = QuvloxScope.of(context);
    final List<AppGroup> groups = state.visibleGroups;
    final AppGroup? top = _biggestBackground(groups);
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.borderSubtle),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 10, 13, 10),
            child: Row(
              children: <Widget>[
                Text('Grouped applications', style: Qt.ui(c, 12.5, weight: FontWeight.w600)),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(color: c.disabledBg, borderRadius: BorderRadius.circular(4)),
                  child: Text('${state.groups.length}', style: Qt.mono(c, 9.5, weight: FontWeight.w600, color: c.textSecondary)),
                ),
                const Spacer(),
                Text('One row per executable · children aggregated · CPU % is share of all cores',
                    style: Qt.ui(c, 10, color: c.textSecondary)),
              ],
            ),
          ),
          Container(height: 1, color: c.borderSubtle),
          _HeaderRow(colors: c),
          Container(height: 1, color: c.borderSubtle),
          Expanded(
            child: groups.isEmpty
                ? Center(child: Text('No processes match this filter.', style: Qt.ui(c, 11.5, color: c.textSecondary)))
                : ListView.builder(
                    padding: EdgeInsets.zero,
                    itemExtent: 56,
                    itemCount: groups.length,
                    itemBuilder: (BuildContext context, int index) => _GroupRow(
                      group: groups[index],
                      last: index == groups.length - 1,
                      isTop: identical(groups[index], top),
                    ),
                  ),
          ),
          Container(height: 1, color: c.borderSubtle),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
            child: Row(
              children: <Widget>[
                Text('${groups.length} of ${state.groups.length} groups shown', style: Qt.mono(c, 9.5, color: c.textSecondary)),
                const Spacer(),
                Text(
                  'Total ${Fmt.gb(state.groups.fold<int>(0, (int a, AppGroup g) => a + g.workingSetBytes))} GB across ${state.processCount} processes',
                  style: Qt.mono(c, 9.5, color: c.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The single biggest background app gets the terracotta marker. That is the
/// only place a non-action row is allowed to use the accent.
AppGroup? _biggestBackground(List<AppGroup> groups) {
  AppGroup? top;
  for (final AppGroup g in groups) {
    if (g.hasWindow || g.isProtected) continue;
    if (top == null || g.workingSetBytes > top.workingSetBytes) top = g;
  }
  return top;
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow({required this.colors});

  final QuvloxColors colors;

  @override
  Widget build(BuildContext context) {
    final QuvloxColors c = colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(13, 7, 13, 7),
      child: Row(
        children: <Widget>[
          Expanded(child: Text('APPLICATION', style: Qt.micro(c, size: 8.5))),
          SizedBox(width: 56, child: Center(child: Text('PROCS', style: Qt.micro(c, size: 8.5)))),
          SizedBox(width: 96, child: Align(alignment: Alignment.centerRight, child: Text('MEMORY · MB', style: Qt.micro(c, size: 8.5)))),
          SizedBox(width: 92, child: Align(alignment: Alignment.centerRight, child: Text('CPU · %', style: Qt.micro(c, size: 8.5)))),
          SizedBox(width: 108, child: Padding(padding: const EdgeInsets.only(left: 4), child: Text('STATE', style: Qt.micro(c, size: 8.5)))),
          SizedBox(width: 100, child: Align(alignment: Alignment.centerRight, child: Text('ACTION', style: Qt.micro(c, size: 8.5)))),
        ],
      ),
    );
  }
}

class _GroupRow extends StatelessWidget {
  const _GroupRow({required this.group, required this.last, required this.isTop});

  final AppGroup group;
  final bool last;
  final bool isTop;

  @override
  Widget build(BuildContext context) {
    final QuvloxColors c = QuvloxScope.of(context);
    final bool background = !group.hasWindow;
    final String initial = group.name.isEmpty ? '?' : group.name.substring(0, 1).toUpperCase();

    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: last ? Colors.transparent : c.borderSubtle)),
      ),
      child: Stack(
        children: <Widget>[
          if (isTop)
            Positioned(
              left: 0,
              top: 8,
              bottom: 8,
              child: Container(width: 2, color: c.accent),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 0, 13, 0),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 24,
                        height: 24,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: c.surfaceSubtle,
                          border: Border.all(color: c.borderSubtle),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(initial, style: Qt.ui(c, 10.5, weight: FontWeight.w700, color: c.textSecondary)),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Flexible(child: Text(group.name, overflow: TextOverflow.ellipsis, style: Qt.ui(c, 12.5, weight: FontWeight.w600))),
                                if (group.isProtected) ...<Widget>[
                                  const SizedBox(width: 6),
                                  _Tag(text: 'protected', color: c.textSecondary, background: c.disabledBg),
                                ],
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(group.exePath.isEmpty ? 'no image path (access denied)' : group.exePath,
                                overflow: TextOverflow.ellipsis, style: Qt.mono(c, 9.5, color: c.textSecondary)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 56,
                  child: Center(
                    child: Text.rich(TextSpan(children: <InlineSpan>[
                      TextSpan(text: '${group.processCount}', style: Qt.mono(c, 11.5, color: c.textPrimary)),
                      TextSpan(text: ' procs', style: Qt.mono(c, 8.5, color: c.textSecondary)),
                    ])),
                  ),
                ),
                SizedBox(
                  width: 96,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text.rich(TextSpan(children: <InlineSpan>[
                      TextSpan(text: Fmt.mb(group.workingSetBytes), style: Qt.mono(c, 12, color: c.textPrimary)),
                      TextSpan(text: ' MB', style: Qt.mono(c, 9, color: c.textSecondary)),
                    ])),
                  ),
                ),
                SizedBox(
                  width: 92,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text.rich(TextSpan(children: <InlineSpan>[
                      TextSpan(text: Fmt.pct(group.cpuPercent), style: Qt.mono(c, 11.5, color: c.textPrimary)),
                      TextSpan(text: ' %', style: Qt.mono(c, 9, color: c.textSecondary)),
                    ])),
                  ),
                ),
                SizedBox(
                  width: 108,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: _Tag(
                        text: background ? 'background' : 'visible window',
                        color: background ? c.warning : c.info,
                        background: background ? c.warningSubtle : c.infoSubtle,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 100, child: Align(alignment: Alignment.centerRight, child: _KillButton(group: group))),
              ],
            ),
          ),
        ],
      ),
    );
  }

}

class _Tag extends StatelessWidget {
  const _Tag({required this.text, required this.color, required this.background});

  final String text;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(4)),
      child: Text(text.toUpperCase(), style: Qt.micro(QuvloxScope.of(context), color: color, size: 8.5)),
    );
  }
}

class _KillButton extends StatelessWidget {
  const _KillButton({required this.group});

  final AppGroup group;

  @override
  Widget build(BuildContext context) {
    final QuvloxColors c = QuvloxScope.of(context);
    final ProcessCubit cubit = context.read<ProcessCubit>();
    if (group.isProtected) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(border: Border.all(color: c.borderSubtle), borderRadius: BorderRadius.circular(5)),
        child: Text('Protected', style: Qt.ui(c, 10, weight: FontWeight.w600, color: c.disabledText)),
      );
    }
    return GestureDetector(
      onTap: () => _confirm(context, cubit),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: c.accent.withValues(alpha: 0.13),
            border: Border.all(color: c.accent.withValues(alpha: 0.55)),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              QuvloxGlyph(Glyph.kill, color: c.accent, size: 9),
              const SizedBox(width: 4),
              Text('Kill tree', style: Qt.ui(c, 10, weight: FontWeight.w700, color: c.accent)),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirm(BuildContext context, ProcessCubit cubit) async {
    if (!group.hasWindow) {
      await cubit.killGroup(group);
      return;
    }
    final QuvloxColors c = QuvloxScope.of(context);
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        backgroundColor: c.surfaceElevated,
        title: Text('Kill ${group.name}?', style: Qt.ui(c, 14, weight: FontWeight.w600)),
        content: Text(
          '${group.processCount} processes will be terminated. This app has a visible window, so it may lose unsaved work.',
          style: Qt.ui(c, 12, color: c.textSecondary),
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text('Cancel', style: Qt.ui(c, 12))),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('Kill tree', style: Qt.ui(c, 12, weight: FontWeight.w700, color: c.accent)),
          ),
        ],
      ),
    );
    if (ok ?? false) await cubit.killGroup(group);
  }
}

// ---------------------------------------------------------------------------
// Side rail
// ---------------------------------------------------------------------------

class _SideRail extends StatelessWidget {
  const _SideRail({required this.state});

  final ProcessState state;

  @override
  Widget build(BuildContext context) {
    final QuvloxColors c = QuvloxScope.of(context);
    final Telemetry t = state.telemetry;
    // Scrollable: on a 1366x768 laptop the three cards are taller than the
    // rail, and a clipped card is worse than a scrollbar.
    return SingleChildScrollView(
      child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _RailCard(
          title: 'Protected processes',
          trailing: _Tag(text: 'locked', color: c.success, background: c.successSubtle),
          children: <Widget>[
            for (final String name in kProtectedPreview)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: <Widget>[
                    QuvloxGlyph(Glyph.lock, color: c.textSecondary, size: 10),
                    const SizedBox(width: 7),
                    Text(name, style: Qt.mono(c, 10.5)),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            Text(
              'Plus every process running out of C:\\Windows. Never killed, never frozen.',
              style: Qt.ui(c, 9.5, color: c.textSecondary),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _RailCard(
          title: 'C: drive',
          trailing: _Tag(text: 'read only', color: c.info, background: c.infoSubtle),
          children: <Widget>[
            Text('FREE SPACE', style: Qt.micro(c, size: 8)),
            const SizedBox(height: 3),
            Text.rich(TextSpan(children: <InlineSpan>[
              TextSpan(text: Fmt.gb(t.diskFreeBytes), style: Qt.mono(c, 17, weight: FontWeight.w600)),
              TextSpan(text: ' GB of ${Fmt.gb(t.diskTotalBytes)} GB', style: Qt.mono(c, 9.5, color: c.textSecondary)),
            ])),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: SizedBox(
                height: 5,
                child: Row(
                  children: <Widget>[
                    Expanded(flex: (t.diskFreePercent * 10).round().clamp(1, 1000).toInt(), child: Container(color: c.chart1)),
                    Expanded(flex: ((100 - t.diskFreePercent) * 10).round().clamp(1, 1000).toInt(), child: Container(color: c.disabledBg)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text('The cleaner lands in phase 5. This build only reports the number.',
                style: Qt.ui(c, 9.5, color: c.textSecondary)),
          ],
        ),
        const SizedBox(height: 12),
        _RailCard(
          title: 'This build · phase 1',
          trailing: _Tag(text: 'no admin', color: c.success, background: c.successSubtle),
          children: <Widget>[
            for (final String line in <String>[
              'Live grouped process list',
              'Kill process tree per app',
              'Protected whitelist',
              'Machine telemetry header',
            ])
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: <Widget>[
                    Container(width: 4, height: 4, decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle)),
                    const SizedBox(width: 7),
                    Text(line, style: Qt.ui(c, 10.5, color: c.textPrimary)),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            Text('Next: tray icon, popup and the floating widget (phase 2).',
                style: Qt.ui(c, 9.5, color: c.textSecondary)),
          ],
        ),
      ],
      ),
    );
  }
}

const List<String> kProtectedPreview = <String>[
  'csrss.exe',
  'lsass.exe',
  'wininit.exe',
  'services.exe',
  'explorer.exe',
  'svchost.exe',
];

class _RailCard extends StatelessWidget {
  const _RailCard({required this.title, required this.trailing, required this.children});

  final String title;
  final Widget trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final QuvloxColors c = QuvloxScope.of(context);
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.borderSubtle),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(11, 9, 11, 9),
            child: Row(
              children: <Widget>[
                Expanded(child: Text(title, style: Qt.ui(c, 11.5, weight: FontWeight.w600))),
                trailing,
              ],
            ),
          ),
          Container(height: 1, color: c.borderSubtle),
          Padding(padding: const EdgeInsets.fromLTRB(11, 9, 11, 11), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children)),
        ],
      ),
    );
  }
}
