import 'dart:async';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/models/process_group.dart';
import '../../core/safety/protected_processes.dart';
import '../../core/windows/process_engine.dart';

enum GroupFilter { all, background, highRam }

enum GroupSort { memory, cpu, name }

/// One kill, kept for the session log in the rail. Real events only.
class KillEvent {
  const KillEvent({
    required this.at,
    required this.name,
    required this.processCount,
    required this.bytes,
    required this.killed,
  });

  final DateTime at;
  final String name;
  final int processCount;
  final int bytes;
  final int killed;
}

/// An app the user froze. [pids] is what we suspended, so unfreeze can resume
/// exactly those, and any new pid under the same exe is blocked on sight.
class FrozenApp {
  const FrozenApp({
    required this.name,
    required this.exePath,
    required this.pids,
    required this.bytes,
    required this.since,
  });

  final String name;
  final String exePath;
  final Set<int> pids;
  final int bytes;
  final DateTime since;
}

class ProcessState {
  const ProcessState({
    required this.groups,
    required this.telemetry,
    required this.query,
    required this.filter,
    required this.sort,
    required this.lastAction,
    required this.processCount,
    required this.ticks,
    required this.kills,
    required this.frozen,
  });

  final List<AppGroup> groups;
  final Telemetry telemetry;
  final String query;
  final GroupFilter filter;
  final GroupSort sort;
  final String? lastAction;
  final int processCount;
  final int ticks;
  final List<KillEvent> kills;

  /// Keyed by lowercase exe path, the same key [AppGroup] uses.
  final Map<String, FrozenApp> frozen;

  static const ProcessState initial = ProcessState(
    groups: <AppGroup>[],
    telemetry: Telemetry.empty,
    query: '',
    filter: GroupFilter.all,
    sort: GroupSort.memory,
    lastAction: null,
    processCount: 0,
    ticks: 0,
    kills: <KillEvent>[],
    frozen: <String, FrozenApp>{},
  );

  List<AppGroup> get visibleGroups {
    final String needle = query.trim().toLowerCase();
    final List<AppGroup> list = groups.where((AppGroup g) {
      if (needle.isNotEmpty &&
          !g.name.toLowerCase().contains(needle) &&
          !g.exePath.toLowerCase().contains(needle)) {
        return false;
      }
      switch (filter) {
        case GroupFilter.all:
          return true;
        case GroupFilter.background:
          return !g.hasWindow;
        case GroupFilter.highRam:
          return g.workingSetBytes >= 500 * 1024 * 1024;
      }
    }).toList();

    list.sort((AppGroup a, AppGroup b) {
      switch (sort) {
        case GroupSort.memory:
          return b.workingSetBytes.compareTo(a.workingSetBytes);
        case GroupSort.cpu:
          return b.cpuPercent.compareTo(a.cpuPercent);
        case GroupSort.name:
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      }
    });
    return list;
  }

  int get backgroundCount => groups.where((AppGroup g) => !g.hasWindow).length;

  int get highRamCount => groups.where((AppGroup g) => g.workingSetBytes >= 500 * 1024 * 1024).length;

  /// The one row the user most likely came here to kill: the biggest app with
  /// no visible window. Null when everything in the background is protected.
  AppGroup? get largestBackground {
    AppGroup? top;
    for (final AppGroup g in groups) {
      if (g.hasWindow || g.isProtected) continue;
      if (top == null || g.workingSetBytes > top.workingSetBytes) top = g;
    }
    return top;
  }

  int get killedBytes => kills.fold<int>(0, (int sum, KillEvent e) => sum + e.bytes);

  bool get memoryPressure => telemetry.ramPercent >= 85;

  bool isFrozen(String key) => frozen.containsKey(key);

  List<FrozenApp> get frozenApps => frozen.values.toList(growable: false);

  int get frozenBytes => frozen.values.fold<int>(0, (int sum, FrozenApp a) => sum + a.bytes);

  ProcessState copyWith({
    List<AppGroup>? groups,
    Telemetry? telemetry,
    String? query,
    GroupFilter? filter,
    GroupSort? sort,
    String? lastAction,
    int? processCount,
    int? ticks,
    List<KillEvent>? kills,
    Map<String, FrozenApp>? frozen,
  }) =>
      ProcessState(
        groups: groups ?? this.groups,
        telemetry: telemetry ?? this.telemetry,
        query: query ?? this.query,
        filter: filter ?? this.filter,
        sort: sort ?? this.sort,
        lastAction: lastAction ?? this.lastAction,
        processCount: processCount ?? this.processCount,
        ticks: ticks ?? this.ticks,
        kills: kills ?? this.kills,
        frozen: frozen ?? this.frozen,
      );
}

class ProcessCubit extends Cubit<ProcessState> {
  ProcessCubit() : super(ProcessState.initial);

  static const int _historyLength = 60;
  static const int _logLength = 6;

  Timer? _timer;
  bool _busy = false;
  Map<int, int> _lastCpu = <int, int>{};
  int _lastWallUs = DateTime.now().microsecondsSinceEpoch;
  final List<double> _cpuHistory = <double>[];
  final List<double> _ramHistory = <double>[];

  void start() {
    _timer?.cancel();
    unawaited(_tick());
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => unawaited(_tick()));
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }

  Future<void> refresh() => _tick();

  void setQuery(String value) => emit(state.copyWith(query: value));

  void setFilter(GroupFilter value) => emit(state.copyWith(filter: value));

  void setSort(GroupSort value) => emit(state.copyWith(sort: value));

  /// Suspends every process of the app and remembers them. From then on the
  /// watchdog in [_tick] terminates any new pid under the same exe, so the app
  /// cannot start itself again.
  Future<void> freezeGroup(AppGroup group) async {
    final String? blocked = protectionReason(
      name: group.name,
      exePath: group.exePath,
      pid: group.pids.isEmpty ? 0 : group.pids.first,
      selfPid: ProcessEngine.selfPid,
    );
    if (blocked != null) {
      emit(state.copyWith(lastAction: '${group.name} is protected ($blocked) and was not frozen'));
      return;
    }

    final FreezeOutcome outcome = ProcessEngine.suspendProcesses(group.pids);
    if (!outcome.ok) {
      emit(state.copyWith(lastAction: 'Could not freeze ${group.name}: ${outcome.error}'));
      return;
    }

    final Map<String, FrozenApp> next = Map<String, FrozenApp>.from(state.frozen);
    next[group.key] = FrozenApp(
      name: group.name,
      exePath: group.exePath,
      pids: group.pids.toSet(),
      bytes: group.workingSetBytes,
      since: DateTime.now(),
    );
    emit(state.copyWith(
      frozen: next,
      lastAction: 'Froze ${group.name}: ${outcome.done} of ${group.processCount} processes suspended. '
          'Memory is still held, and new copies are blocked.',
    ));
    await _tick();
  }

  Future<void> unfreeze(String key) async {
    final FrozenApp? app = state.frozen[key];
    if (app == null) return;

    final Set<int> targets = <int>{...app.pids};
    for (final AppGroup g in state.groups) {
      if (g.key == key) targets.addAll(g.pids);
    }
    final FreezeOutcome outcome = ProcessEngine.resumeProcesses(targets.toList());

    final Map<String, FrozenApp> next = Map<String, FrozenApp>.from(state.frozen)..remove(key);
    emit(state.copyWith(
      frozen: next,
      lastAction: outcome.ok
          ? 'Unfroze ${app.name}: ${outcome.done} processes resumed'
          : 'Could not resume ${app.name}: ${outcome.error}',
    ));
    await _tick();
  }

  /// Resumes everything before the app exits. A suspended process with no
  /// owner is a trap, so normal exit never leaves one behind.
  Future<void> shutdown() async {
    for (final FrozenApp app in state.frozen.values) {
      ProcessEngine.resumeProcesses(app.pids.toList());
    }
    exit(0);
  }

  Future<void> killGroup(AppGroup group) async {
    if (group.isProtected) {
      emit(state.copyWith(lastAction: '${group.name} is protected and was not touched'));
      return;
    }
    final int killed = ProcessEngine.killProcesses(group.pids);
    final Map<String, FrozenApp> stillFrozen = Map<String, FrozenApp>.from(state.frozen)..remove(group.key);
    final List<KillEvent> log = <KillEvent>[
      KillEvent(
        at: DateTime.now(),
        name: group.name,
        processCount: group.processCount,
        bytes: group.workingSetBytes,
        killed: killed,
      ),
      ...state.kills,
    ].take(_logLength).toList();

    emit(state.copyWith(
      kills: log,
      frozen: stillFrozen,
      lastAction: killed == group.processCount
          ? 'Killed ${group.name}: $killed of ${group.processCount} processes'
          : 'Killed $killed of ${group.processCount} processes in ${group.name}. The rest refused to die.',
    ));
    await _tick();
  }

  Future<void> _tick() async {
    if (_busy || isClosed) return;
    _busy = true;
    try {
      final int nowUs = DateTime.now().microsecondsSinceEpoch;
      final int elapsedUs = nowUs - _lastWallUs;
      _lastWallUs = nowUs;

      final MachineStats stats = ProcessEngine.machineStats();
      final List<ProcSample> samples = await ProcessEngine.snapshot();
      if (isClosed) return;

      final int selfPid = ProcessEngine.selfPid;
      final List<AppGroup> groups = ProcessEngine.group(
        samples,
        previousCpu: _lastCpu,
        elapsedUs: elapsedUs,
        cores: Platform.numberOfProcessors,
        selfPid: selfPid,
      );
      _lastCpu = <int, int>{for (final ProcSample s in samples) s.pid: s.cpuTime100ns};

      int ownWorkingSet = 0;
      for (final ProcSample s in samples) {
        if (s.pid == selfPid) {
          ownWorkingSet = s.workingSetBytes;
          break;
        }
      }

      // Watchdog: any new pid under a frozen exe is terminated on sight, so a
      // frozen app cannot relaunch itself. One second granularity, by design.
      int blockedInstances = 0;
      for (final FrozenApp app in state.frozen.values) {
        AppGroup? live;
        for (final AppGroup g in groups) {
          if (g.key == app.exePath.toLowerCase()) {
            live = g;
            break;
          }
        }
        if (live == null) continue;
        final List<int> fresh = <int>[];
        for (final int pid in live.pids) {
          if (!app.pids.contains(pid)) fresh.add(pid);
        }
        if (fresh.isEmpty) continue;
        blockedInstances += ProcessEngine.killProcesses(fresh);
      }

      final double ramPercent =
          stats.ramTotalBytes == 0 ? 0 : stats.ramUsedBytes / stats.ramTotalBytes * 100;
      _cpuHistory.add(stats.cpuPercent);
      _ramHistory.add(ramPercent);
      if (_cpuHistory.length > _historyLength) _cpuHistory.removeAt(0);
      if (_ramHistory.length > _historyLength) _ramHistory.removeAt(0);

      emit(state.copyWith(
        groups: groups,
        processCount: samples.length,
        ticks: state.ticks + 1,
        lastAction: blockedInstances > 0
            ? 'Blocked $blockedInstances new process${blockedInstances == 1 ? '' : 'es'} from frozen apps'
            : null,
        telemetry: Telemetry(
          cpuPercent: stats.cpuPercent,
          ramUsedBytes: stats.ramUsedBytes,
          ramTotalBytes: stats.ramTotalBytes,
          diskFreeBytes: stats.diskFreeBytes,
          diskTotalBytes: stats.diskTotalBytes,
          ownPid: selfPid,
          ownWorkingSetBytes: ownWorkingSet,
          cpuHistory: List<double>.unmodifiable(_cpuHistory),
          ramHistory: List<double>.unmodifiable(_ramHistory),
        ),
      ));
    } catch (error) {
      if (!isClosed) {
        emit(state.copyWith(lastAction: 'Sampling failed: $error'));
      }
    } finally {
      _busy = false;
    }
  }
}
