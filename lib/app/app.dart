import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/models/process_group.dart';
import '../core/safety/protected_processes.dart';
import '../core/windows/window_chrome.dart';
import '../features/process_manager/process_cubit.dart';
import '../features/process_manager/process_page.dart';
import 'theme/quvlox_theme.dart';

class SysPulseApp extends StatelessWidget {
  const SysPulseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return QuvloxScope(
      colors: quvloxDark,
      child: MaterialApp(
        title: 'SysPulse',
        debugShowCheckedModeBanner: false,
        theme: buildQuvloxTheme(quvloxDark),
        home: const AppShell(),
      ),
    );
  }
}

class AppShell extends StatelessWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context) {
    final QuvloxColors c = QuvloxScope.of(context);
    return Scaffold(
      backgroundColor: c.background,
      body: Column(
        children: <Widget>[
          if (WindowChrome.frameless) const _TitleBar(),
          const Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _Sidebar(),
                Expanded(child: ProcessPage()),
              ],
            ),
          ),
          const _StatusBar(),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Title bar (only when the Win32 caption was removed)
// ---------------------------------------------------------------------------

class _TitleBar extends StatelessWidget {
  const _TitleBar();

  @override
  Widget build(BuildContext context) {
    final QuvloxColors c = QuvloxScope.of(context);
    final double dpr = MediaQuery.devicePixelRatioOf(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanUpdate: (DragUpdateDetails d) => WindowChrome.moveBy(d.delta.dx * dpr, d.delta.dy * dpr),
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          color: c.surface,
          border: Border(bottom: BorderSide(color: c.borderSubtle)),
        ),
        child: Row(
          children: <Widget>[
            const SizedBox(width: 14),
            Container(
              width: 20,
              height: 20,
              alignment: Alignment.center,
              decoration: BoxDecoration(gradient: c.brandGradient, borderRadius: BorderRadius.circular(6)),
              child: QuvloxGlyph(Glyph.pulse, color: c.onPrimary, size: 12),
            ),
            const SizedBox(width: 10),
            Text('SysPulse', style: Qt.display(c, 13.5)),
            const SizedBox(width: 8),
            Text('v0.1.0', style: Qt.mono(c, 10, color: c.textSecondary)),
            const SizedBox(width: 10),
            Container(width: 1, height: 14, color: c.borderSubtle),
            const SizedBox(width: 10),
            Container(width: 6, height: 6, decoration: BoxDecoration(color: c.success, shape: BoxShape.circle)),
            const SizedBox(width: 6),
            Text('no admin required · phase 1', style: Qt.mono(c, 10, color: c.textSecondary)),
            const Spacer(),
            const _WindowButton(glyph: Glyph.minus, onTap: WindowChrome.minimize),
            const _WindowButton(glyph: Glyph.square, onTap: WindowChrome.toggleMaximize),
            _WindowButton(
              glyph: Glyph.close,
              // Resumes anything frozen before the process dies, so a frozen
              // app is never left suspended with nothing to resume it.
              onTap: () => context.read<ProcessCubit>().shutdown(),
              danger: true,
            ),
            const SizedBox(width: 6),
          ],
        ),
      ),
    );
  }
}

class _WindowButton extends StatelessWidget {
  const _WindowButton({required this.glyph, required this.onTap, this.danger = false});

  final Glyph glyph;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final QuvloxColors c = QuvloxScope.of(context);
    return GestureDetector(
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Container(
          width: 32,
          height: 28,
          alignment: Alignment.center,
          margin: const EdgeInsets.symmetric(horizontal: 1),
          child: QuvloxGlyph(glyph, color: danger ? c.accent : c.textSecondary, size: 13),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Sidebar
// ---------------------------------------------------------------------------

class _Sidebar extends StatelessWidget {
  const _Sidebar();

  @override
  Widget build(BuildContext context) {
    final QuvloxColors c = QuvloxScope.of(context);
    return Container(
      width: 216,
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 12),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(right: BorderSide(color: c.borderSubtle)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _DeviceCard(),
          const SizedBox(height: 16),
          Text('MONITOR', style: Qt.micro(c, size: 9)),
          const SizedBox(height: 6),
          const _NavItem(icon: Glyph.chip, label: 'Process Monitor', active: true),
          const _NavItem(icon: Glyph.shield, label: 'App Blocker & Freeze', phase: 'p3'),
          const _NavItem(icon: Glyph.power, label: 'RAM & CPU Optimizer', phase: 'p4'),
          const _NavItem(icon: Glyph.disk, label: 'C: Drive Cleaner', phase: 'p5'),
          const SizedBox(height: 14),
          Container(height: 1, color: c.borderSubtle),
          const SizedBox(height: 14),
          Text('SYSTEM', style: Qt.micro(c, size: 9)),
          const SizedBox(height: 6),
          const _NavItem(icon: Glyph.power, label: 'Startup & Tasks', phase: 'p3'),
          const _NavItem(icon: Glyph.gear, label: 'Settings', phase: 'later'),
          const Spacer(),
          Container(
            padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
            decoration: BoxDecoration(
              color: c.surfaceSubtle,
              border: Border.all(color: c.borderSubtle),
              borderRadius: BorderRadius.circular(7),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    QuvloxGlyph(Glyph.lock, color: c.success, size: 12),
                    const SizedBox(width: 7),
                    Text('Whitelist locked', style: Qt.ui(c, 11, weight: FontWeight.w600)),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${kProtectedNames.length} protected names plus everything in C:\\Windows. Nothing in this build can kill them.',
                  style: Qt.ui(c, 9.5, color: c.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DeviceCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final QuvloxColors c = QuvloxScope.of(context);
    final String name = Platform.environment['COMPUTERNAME'] ?? 'this PC';
    return BlocBuilder<ProcessCubit, ProcessState>(
      builder: (BuildContext context, ProcessState state) {
        final Telemetry t = state.telemetry;
        return Container(
          padding: const EdgeInsets.fromLTRB(9, 8, 9, 9),
          decoration: BoxDecoration(
            color: c.surfaceSubtle,
            border: Border.all(color: c.borderSubtle),
            borderRadius: BorderRadius.circular(7),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(name, style: Qt.ui(c, 11.5, weight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(
                '${Platform.numberOfProcessors} core${Platform.numberOfProcessors == 1 ? '' : 's'} · ${Fmt.gb0(t.ramTotalBytes)} GB · C: ${Fmt.gb0(t.diskTotalBytes)} GB',
                style: Qt.mono(c, 9, color: c.textSecondary),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.icon, required this.label, this.active = false, this.phase});

  final Glyph icon;
  final String label;
  final bool active;
  final String? phase;

  @override
  Widget build(BuildContext context) {
    final QuvloxColors c = QuvloxScope.of(context);
    final bool enabled = phase == null;
    return Container(
      height: 31,
      margin: const EdgeInsets.only(bottom: 1),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: active ? c.surfaceSubtle : Colors.transparent,
        border: Border.all(color: active ? c.borderSubtle : Colors.transparent),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        children: <Widget>[
          QuvloxGlyph(icon, color: active ? c.primary : c.textSecondary, size: 14),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: Qt.ui(
                c,
                12,
                weight: active ? FontWeight.w600 : FontWeight.w500,
                color: enabled ? c.textPrimary : c.disabledText,
              ),
            ),
          ),
          if (phase != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(color: c.disabledBg, borderRadius: BorderRadius.circular(4)),
              child: Text(phase!, style: Qt.mono(c, 8.5, color: c.disabledText)),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Status bar
// ---------------------------------------------------------------------------

class _StatusBar extends StatelessWidget {
  const _StatusBar();

  @override
  Widget build(BuildContext context) {
    final QuvloxColors c = QuvloxScope.of(context);
    return BlocBuilder<ProcessCubit, ProcessState>(
      builder: (BuildContext context, ProcessState state) {
        final Telemetry t = state.telemetry;
        final String? action = state.lastAction;
        return Container(
          height: 26,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: c.surface,
            border: Border(top: BorderSide(color: c.borderSubtle)),
          ),
          child: Row(
            children: <Widget>[
              Container(width: 6, height: 6, decoration: BoxDecoration(color: c.success, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Text('engine live · 1 s poll', style: Qt.mono(c, 9.5, color: c.textSecondary)),
              const SizedBox(width: 14),
              Text('${state.groups.length} groups / ${state.processCount} processes',
                  style: Qt.mono(c, 9.5, color: c.textSecondary)),
              const SizedBox(width: 14),
              Text('${kProtectedNames.length} protected names', style: Qt.mono(c, 9.5, color: c.textSecondary)),
              const Spacer(),
              if (action != null) ...<Widget>[
                Text(action, style: Qt.mono(c, 9.5, color: c.textPrimary)),
                const SizedBox(width: 14),
              ],
              Text(
                'self — RAM ${Fmt.mb(t.ownWorkingSetBytes)} MB · pid ${t.ownPid}',
                style: Qt.mono(c, 9.5, color: c.textSecondary),
              ),
            ],
          ),
        );
      },
    );
  }
}
