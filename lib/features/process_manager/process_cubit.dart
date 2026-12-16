import 'dart:async';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/models/process_group.dart';
import '../../core/windows/process_engine.dart';

enum GroupFilter { all, background, highRam }

enum GroupSort { memory, cpu, name }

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
  });

  final List<AppGroup> groups;
  final Telemetry telemetry;
  final String query;
  final GroupFilter filter;
  final GroupSort sort;
  final String? lastAction;
  final int processCount;
  final int ticks;

  static const ProcessState initial = ProcessState(
    groups: <AppGroup>[],
    telemetry: Telemetry.empty,
    query: '',
    filter: GroupFilter.all,
    sort: GroupSort.memory,
    lastAction: null,
    processCount: 0,
    ticks: 0,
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

  ProcessState copyWith({
    List<AppGroup>? groups,
    Telemetry? telemetry,
    String? query,
    GroupFilter? filter,
    GroupSort? sort,
    String? lastAction,
    int? processCount,
    int? ticks,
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
      );
}

class ProcessCubit extends Cubit<ProcessState> {
  ProcessCubit() : super(ProcessState.initial);

  static const int _historyLength = 60;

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

  Future<void> killGroup(AppGroup group) async {
    if (group.isProtected) {
      emit(state.copyWith(lastAction: '${group.name} is protected and was not touched'));
      return;
    }
    final int killed = ProcessEngine.killProcesses(group.pids);
    emit(state.copyWith(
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
