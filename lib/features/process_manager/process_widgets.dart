import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/quvlox_theme.dart';
import '../../core/models/process_group.dart';
import '../../core/safety/protected_processes.dart';
import 'process_cubit.dart';

// Column widths, shared by the header and the rows so they cannot drift.
const double _wProcs = 52;
const double _wMemory = 88;
const double _wCpu = 76;
const double _wState = 92;
const double _wAction = 150;
const double _gap = 12;
const double _rowHeight = 44;

// ---------------------------------------------------------------------------
// Table
// ---------------------------------------------------------------------------

class ProcessTable extends StatelessWidget {
  const ProcessTable({required this.state, super.key});

  final ProcessState state;

  @override
  Widget build(BuildContext context) {
    final QuvloxColors c = QuvloxScope.of(context);
    final List<AppGroup> groups = state.visibleGroups;
    final int totalBytes = state.groups.fold<int>(0, (int a, AppGroup g) => a + g.workingSetBytes);

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.borderSubtle),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: Row(
              children: <Widget>[
                Text('Applications', style: Qt.ui(c, 12, weight: FontWeight.w600)),
                const SizedBox(width: 7),
                _Count(text: '${state.groups.length}'),
                const Spacer(),
                Text('One row per executable · CPU % is share of all cores',
                    style: Qt.ui(c, 9.5, color: c.textSecondary)),
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: c.borderSubtle),
          const _HeaderRow(),
          Divider(height: 1, thickness: 1, color: c.borderSubtle),
          Expanded(
            child: groups.isEmpty
                ? Center(child: Text('No processes match this filter.', style: Qt.ui(c, 11, color: c.textSecondary)))
                : ListView.builder(
                    padding: EdgeInsets.zero,
                    itemExtent: _rowHeight,
                    itemCount: groups.length,
                    itemBuilder: (BuildContext context, int index) => _Row(
                      group: groups[index],
                      last: index == groups.length - 1,
                      isTop: identical(groups[index], state.largestBackground),
                      isFrozen: state.isFrozen(groups[index].key),
                    ),
                  ),
          ),
          Divider(height: 1, thickness: 1, color: c.borderSubtle),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: <Widget>[
                Text('${groups.length} of ${state.groups.length} groups', style: Qt.mono(c, 9, color: c.textSecondary)),
                const Spacer(),
                Text('${Fmt.gb(totalBytes)} GB across ${state.processCount} processes',
                    style: Qt.mono(c, 9, color: c.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow();

  @override
  Widget build(BuildContext context) {
    final QuvloxColors c = QuvloxScope.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: Row(
        children: <Widget>[
          Expanded(child: Text('APPLICATION', style: Qt.micro(c, size: 8))),
          const SizedBox(width: _gap),
          SizedBox(width: _wProcs, child: Text('PROCS', textAlign: TextAlign.center, style: Qt.micro(c, size: 8))),
          const SizedBox(width: _gap),
          SizedBox(width: _wMemory, child: Text('MEMORY · MB', textAlign: TextAlign.right, style: Qt.micro(c, size: 8))),
          const SizedBox(width: _gap),
          SizedBox(width: _wCpu, child: Text('CPU · %', textAlign: TextAlign.right, style: Qt.micro(c, size: 8))),
          const SizedBox(width: _gap),
          SizedBox(width: _wState, child: Text('STATE', style: Qt.micro(c, size: 8))),
          const SizedBox(width: _gap),
          SizedBox(width: _wAction, child: Text('ACTION', textAlign: TextAlign.right, style: Qt.micro(c, size: 8))),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.group, required this.last, required this.isTop, required this.isFrozen});

  final AppGroup group;
  final bool last;
  final bool isTop;
  final bool isFrozen;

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
          if (isTop) Positioned(left: 0, top: 8, bottom: 8, child: Container(width: 2, color: c.accent)),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
            child: Row(
              children: <Widget>[
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.surfaceSubtle,
                    border: Border.all(color: c.borderSubtle),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(initial, style: Qt.ui(c, 10, weight: FontWeight.w700, color: c.textSecondary)),
                ),
                const SizedBox(width: 8),
                Text(group.name, style: Qt.ui(c, 12, weight: FontWeight.w600)),
                if (group.isProtected) ...<Widget>[
                  const SizedBox(width: 6),
                  _Tag(text: 'protected', color: c.textSecondary, background: c.disabledBg),
                ],
                if (isFrozen) ...<Widget>[
                  const SizedBox(width: 6),
                  _Tag(text: 'frozen', color: c.primary, background: c.surfaceSubtle),
                ],
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    group.exePath.isEmpty ? 'image path not readable (access denied)' : group.exePath,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Qt.mono(c, 9, color: c.textSecondary),
                  ),
                ),
                const SizedBox(width: _gap),
                SizedBox(
                  width: _wProcs,
                  child: Text.rich(
                    TextSpan(children: <InlineSpan>[
                      TextSpan(text: '${group.processCount}', style: Qt.mono(c, 11, color: c.textPrimary)),
                      TextSpan(text: ' procs', style: Qt.mono(c, 8, color: c.textSecondary)),
                    ]),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(width: _gap),
                SizedBox(
                  width: _wMemory,
                  child: Text.rich(
                    TextSpan(children: <InlineSpan>[
                      TextSpan(text: Fmt.mb(group.workingSetBytes), style: Qt.mono(c, 12, weight: FontWeight.w600, color: c.textPrimary)),
                      TextSpan(text: ' MB', style: Qt.mono(c, 8.5, color: c.textSecondary)),
                    ]),
                    textAlign: TextAlign.right,
                  ),
                ),
                const SizedBox(width: _gap),
                SizedBox(
                  width: _wCpu,
                  child: Text.rich(
                    TextSpan(children: <InlineSpan>[
                      TextSpan(text: Fmt.pct(group.cpuPercent), style: Qt.mono(c, 10.5, color: c.textSecondary)),
                      TextSpan(text: ' %', style: Qt.mono(c, 8.5, color: c.textSecondary)),
                    ]),
                    textAlign: TextAlign.right,
                  ),
                ),
                const SizedBox(width: _gap),
                SizedBox(
                  width: _wState,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _Tag(
                      text: background ? 'background' : 'visible window',
                      color: background ? c.warning : c.info,
                      background: background ? c.warningSubtle : c.infoSubtle,
                    ),
                  ),
                ),
                const SizedBox(width: _gap),
                SizedBox(
                  width: _wAction,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        FreezeButton(group: group, frozen: isFrozen),
                        const SizedBox(width: 5),
                        KillButton(group: group),
                      ],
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
}

class _Count extends StatelessWidget {
  const _Count({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final QuvloxColors c = QuvloxScope.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(color: c.disabledBg, borderRadius: BorderRadius.circular(4)),
      child: Text(text, style: Qt.mono(c, 9, weight: FontWeight.w600, color: c.textSecondary)),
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
      child: Text(text.toUpperCase(), style: Qt.micro(QuvloxScope.of(context), color: color, size: 8)),
    );
  }
}

/// Belt and braces: the engine sets [AppGroup.isProtected] from the whitelist,
/// and this re-checks the same whitelist from the group's own fields so a
/// missing flag can never turn a system process into a live kill button.
bool isLockedGroup(AppGroup group) =>
    group.isProtected ||
    isProtectedProcess(
      name: group.name,
      exePath: group.exePath,
      pid: group.pids.isEmpty ? 0 : group.pids.first,
      selfPid: 0,
    );

/// Freeze suspends every thread and starts the watchdog. It is not a kill and
/// it frees nothing, so the control never pretends otherwise.
class FreezeButton extends StatelessWidget {
  const FreezeButton({required this.group, required this.frozen, super.key});

  final AppGroup group;
  final bool frozen;

  @override
  Widget build(BuildContext context) {
    final QuvloxColors c = QuvloxScope.of(context);
    final ProcessCubit cubit = context.read<ProcessCubit>();

    if (isLockedGroup(group)) return const SizedBox.shrink();

    return GestureDetector(
      onTap: () => frozen ? cubit.unfreeze(group.key) : cubit.freezeGroup(group),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
          decoration: BoxDecoration(
            border: Border.all(color: frozen ? c.primary.withValues(alpha: 0.6) : c.borderSubtle),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Text(
            frozen ? 'Unfreeze' : 'Freeze',
            style: Qt.ui(c, 9.5, weight: FontWeight.w700, color: frozen ? c.primary : c.textPrimary),
          ),
        ),
      ),
    );
  }
}

/// The only control that may use the terracotta accent.
class KillButton extends StatelessWidget {
  const KillButton({required this.group, this.dense = false, super.key});

  final AppGroup group;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final QuvloxColors c = QuvloxScope.of(context);
    final ProcessCubit cubit = context.read<ProcessCubit>();

    if (isLockedGroup(group)) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: BoxDecoration(border: Border.all(color: c.borderSubtle), borderRadius: BorderRadius.circular(5)),
        child: Text('Protected', style: Qt.ui(c, 9.5, weight: FontWeight.w600, color: c.disabledText)),
      );
    }

    return GestureDetector(
      onTap: () => _confirm(context, cubit),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: dense ? 9 : 7, vertical: dense ? 5 : 4),
          decoration: BoxDecoration(
            color: c.accent.withValues(alpha: 0.13),
            border: Border.all(color: c.accent.withValues(alpha: 0.55)),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              QuvloxGlyph(Glyph.kill, color: c.accent, size: dense ? 10 : 9),
              const SizedBox(width: 4),
              Text('Kill tree', style: Qt.ui(c, dense ? 10.5 : 9.5, weight: FontWeight.w700, color: c.accent)),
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
        title: Text('Kill ${group.name}?', style: Qt.ui(c, 13.5, weight: FontWeight.w600)),
        content: Text(
          '${group.processCount} processes will be terminated. This app has a visible window, so it may lose unsaved work.',
          style: Qt.ui(c, 11.5, color: c.textSecondary),
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text('Cancel', style: Qt.ui(c, 11.5))),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('Kill tree', style: Qt.ui(c, 11.5, weight: FontWeight.w700, color: c.accent)),
          ),
        ],
      ),
    );
    if (ok ?? false) await cubit.killGroup(group);
  }
}

// ---------------------------------------------------------------------------
// Rail: what this session has done, and what cannot be touched.
// ---------------------------------------------------------------------------

class ProcessRail extends StatelessWidget {
  const ProcessRail({required this.state, super.key});

  final ProcessState state;

  @override
  Widget build(BuildContext context) {
    final QuvloxColors c = QuvloxScope.of(context);
    final ProcessCubit cubit = context.read<ProcessCubit>();
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (state.frozenApps.isNotEmpty) ...<Widget>[
            _RailCard(
              title: 'Frozen',
              trailing: _Count(text: '${state.frozenApps.length}'),
              children: <Widget>[
                for (final FrozenApp app in state.frozenApps)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(app.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                                  style: Qt.ui(c, 10.5, weight: FontWeight.w600)),
                              Text('${Fmt.gb(app.bytes)} GB held · ${app.pids.length} procs',
                                  style: Qt.mono(c, 8.5, color: c.textSecondary)),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () => cubit.unfreeze(app.exePath.toLowerCase()),
                          child: MouseRegion(
                            cursor: SystemMouseCursors.click,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                border: Border.all(color: c.primary.withValues(alpha: 0.6)),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text('Unfreeze', style: Qt.ui(c, 9, weight: FontWeight.w700, color: c.primary)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                Divider(height: 14, thickness: 1, color: c.borderSubtle),
                Text(
                  'Suspended, not killed. Memory stays held, new copies are blocked, and closing SysPulse resumes them.',
                  style: Qt.ui(c, 9, color: c.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          _RailCard(
            title: 'Kill log',
            trailing: _Count(text: '${state.kills.length}'),
            children: <Widget>[
              if (state.kills.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text('Nothing killed yet this session.',
                      style: Qt.ui(c, 10, color: c.textSecondary)),
                )
              else
                for (final KillEvent e in state.kills)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: <Widget>[
                        Text(_clock(e.at), style: Qt.mono(c, 9, color: c.textSecondary)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(e.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: Qt.ui(c, 10.5, weight: FontWeight.w600)),
                              Text('${e.killed} of ${e.processCount} procs',
                                  style: Qt.mono(c, 8.5, color: c.textSecondary)),
                            ],
                          ),
                        ),
                        Text('${Fmt.mb(e.bytes)} MB', style: Qt.mono(c, 9.5, color: c.textPrimary)),
                      ],
                    ),
                  ),
              Divider(height: 14, thickness: 1, color: c.borderSubtle),
              Text(
                state.kills.isEmpty
                    ? 'Kills are logged here for this session only.'
                    : '${state.kills.length} app${state.kills.length == 1 ? '' : 's'} · ${Fmt.gb(state.killedBytes)} GB released',
                style: Qt.mono(c, 9, color: c.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _RailCard(
            title: 'Protected',
            trailing: QuvloxGlyph(Glyph.lock, color: c.success, size: 11),
            children: <Widget>[
              Text(
                '${kProtectedNames.length} names plus everything in C:\\Windows. Nothing in this build can kill or freeze them.',
                style: Qt.ui(c, 9.5, color: c.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _clock(DateTime at) =>
      '${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}';
}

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
            padding: const EdgeInsets.fromLTRB(11, 8, 11, 8),
            child: Row(
              children: <Widget>[
                Expanded(child: Text(title, style: Qt.ui(c, 11, weight: FontWeight.w600))),
                trailing,
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: c.borderSubtle),
          Padding(
            padding: const EdgeInsets.fromLTRB(11, 8, 11, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
          ),
        ],
      ),
    );
  }
}
