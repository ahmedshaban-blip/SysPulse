import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/ipc/multi_window_ipc_service.dart';
import '../../../../core/windows/win32_process_control_service.dart';
import '../../../../core/windows/win32_process_service.dart';
import 'process_state.dart';
import '../../../../core/l10n/l10n_fill.dart';
import '../l10n/process_strings.dart';
import '../l10n/process_strings_en.dart';

class ProcessCubit extends Cubit<ProcessState> {
  ProcessCubit({
    this.strings = englishProcessStrings,
    required Win32ProcessService processService,
    required Win32ProcessControlService controlService,
    required MultiWindowIpcService ipcService,
  })  : _processService = processService,
        _controlService = controlService,
        _ipcService = ipcService,
        super(const ProcessState());

  final Win32ProcessService _processService;

  /// The words its messages are built from; the view sets the language.
  ProcessStrings strings;

  void setStrings(ProcessStrings next) => strings = next;
  final Win32ProcessControlService _controlService;
  final MultiWindowIpcService _ipcService;

  Timer? _pollTimer;
  Timer? _feedbackTimer;
  bool _isPolling = false;

  void startPolling() {
    _pollTimer?.cancel();
    refreshNow();
    _pollTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => refreshNow(),
    );
  }

  Future<void> refreshNow() async {
    if (_isPolling) return;
    _isPolling = true;
    try {
      final snapshot = await _processService.captureGroupedSnapshot();
      if (isClosed) return;

      final activeKeys = snapshot.groupedApps
          .map((a) => a.executableName.toLowerCase())
          .toSet();
      final prunedEco = state.ecoQosExecutables.intersection(activeKeys);
      final prunedSuspended =
          state.suspendedExecutables.intersection(activeKeys);

      emit(
        state.copyWith(
          isLoading: false,
          allApps: snapshot.groupedApps,
          totalSystemCpuPercent: snapshot.totalSystemCpuPercent,
          totalProcessCount: snapshot.totalProcessCount,
          ecoQosExecutables: prunedEco,
          suspendedExecutables: prunedSuspended,
        ),
      );
    } finally {
      _isPolling = false;
    }
  }

  void _scheduleAutoDismiss() {
    _feedbackTimer?.cancel();
    _feedbackTimer = Timer(const Duration(seconds: 4), () {
      if (!isClosed) {
        emit(state.copyWith(clearFeedback: true));
      }
    });
  }

  void dismissFeedback() {
    _feedbackTimer?.cancel();
    if (!isClosed) {
      emit(state.copyWith(clearFeedback: true));
    }
  }

  void setSearchQuery(String query) {
    emit(state.copyWith(searchQuery: query, clearFeedback: true));
  }

  void setFilterMode(ProcessFilterMode mode) {
    emit(state.copyWith(filterMode: mode, clearFeedback: true));
  }

  void setSortField(ProcessSortField field) {
    emit(state.copyWith(sortField: field, clearFeedback: true));
  }

  /// Toggles Windows 11 EcoQoS (Efficiency Mode + IDLE_PRIORITY_CLASS) for a grouped app.
  Future<void> toggleEcoQos(GroupedAppProcess app) async {
    final key = app.executableName.toLowerCase();
    final enable = !state.ecoQosExecutables.contains(key);

    try {
      final result = _controlService.setEcoQos(
        executableName: app.executableName,
        pids: app.pids,
        enable: enable,
      );

      final nextSet = Set<String>.of(state.ecoQosExecutables);
      if (enable && result.anySucceeded) {
        nextSet.add(key);
      } else if (!enable) {
        nextSet.remove(key);
      }

      emit(
        state.copyWith(
          ecoQosExecutables: nextSet,
          statusMessage: result.anySucceeded
              ? (enable
                  ? 'Efficiency Mode (EcoQoS) enabled for ${app.displayName} (${result.affectedPids}/${result.totalPids} procs).'
                  : fillTemplate(strings.restoredPriority,
                      <String, String>{'app': app.displayName}))
              : null,
          errorMessage: result.anySucceeded
              ? null
              : fillTemplate(strings.accessDenied,
                  <String, String>{'app': app.executableName}),
        ),
      );
      _scheduleAutoDismiss();
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString(), statusMessage: null));
      _scheduleAutoDismiss();
    }
  }

  /// Toggles native `NtSuspendProcess` / `NtResumeProcess` (0.0% CPU freeze without closing tabs).
  Future<void> toggleSuspend(GroupedAppProcess app) async {
    final key = app.executableName.toLowerCase();
    final suspend = !state.suspendedExecutables.contains(key);

    try {
      final result = _controlService.setSuspended(
        executableName: app.executableName,
        pids: app.pids,
        suspend: suspend,
      );

      final nextSet = Set<String>.of(state.suspendedExecutables);
      if (suspend && result.anySucceeded) {
        nextSet.add(key);
      } else if (!suspend) {
        nextSet.remove(key);
      }

      emit(
        state.copyWith(
          suspendedExecutables: nextSet,
          statusMessage: result.anySucceeded
              ? (suspend
                  ? fillTemplate(strings.suspendedLine, <String, String>{
                      'app': app.displayName,
                      'n': '${result.affectedPids}'
                    })
                  : fillTemplate(strings.resumedLine, <String, String>{
                      'app': app.displayName,
                      'n': '${result.affectedPids}'
                    }))
              : null,
          errorMessage: result.anySucceeded
              ? null
              : fillTemplate(strings.couldNotToggle, <String, String>{
                  'action':
                      suspend ? strings.actionSuspend : strings.actionResume,
                  'app': app.executableName
                }),
        ),
      );
      _scheduleAutoDismiss();
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString(), statusMessage: null));
      _scheduleAutoDismiss();
    }
  }

  /// Applies EcoQoS or Below-Normal priority from CPU Spike Guard or Focus Mode.
  bool applyThrottleToApp(GroupedAppProcess app, {required bool useEcoQos}) {
    if (app.isProtected) return false;
    final res = useEcoQos
        ? _controlService.setEcoQos(
            executableName: app.executableName,
            pids: app.pids,
            enable: true,
          )
        : _controlService.setBelowNormalPriority(
            executableName: app.executableName,
            pids: app.pids,
            enable: true,
          );
    if (res.anySucceeded) {
      final nextEco = Set<String>.of(state.ecoQosExecutables)
        ..add(app.executableName.toLowerCase());
      if (!isClosed) {
        emit(state.copyWith(ecoQosExecutables: nextEco));
      }
      return true;
    }
    return false;
  }

  /// Suspends or resumes an executable by name (used by Focus Mode).
  bool setSuspendedByName(String executableName, {required bool suspend}) {
    final lower = executableName.toLowerCase();
    final matches = state.allApps
        .where((a) => a.executableName.toLowerCase() == lower && !a.isProtected)
        .toList();
    if (matches.isEmpty) return false;
    final app = matches.first;
    final res = _controlService.setSuspended(
      executableName: app.executableName,
      pids: app.pids,
      suspend: suspend,
    );
    if (res.anySucceeded) {
      final nextSet = Set<String>.of(state.suspendedExecutables);
      if (suspend) {
        nextSet.add(lower);
      } else {
        nextSet.remove(lower);
      }
      if (!isClosed) {
        emit(state.copyWith(suspendedExecutables: nextSet));
      }
      return true;
    }
    return false;
  }

  /// Restores Normal priority for all EcoQoS-throttled apps.
  void restoreAllThrottled() {
    for (final app in state.allApps) {
      final key = app.executableName.toLowerCase();
      if (!state.ecoQosExecutables.contains(key) || app.isProtected) continue;
      try {
        _controlService.setEcoQos(
          executableName: app.executableName,
          pids: app.pids,
          enable: false,
        );
      } catch (_) {}
    }
    if (!isClosed) {
      emit(
        state.copyWith(
          ecoQosExecutables: const <String>{},
          statusMessage: strings.restoredAllPriority,
        ),
      );
      _scheduleAutoDismiss();
    }
  }

  /// Safety helper: resumes every suspended process (also called on full app exit).
  void resumeAllSuspended() {
    for (final app in state.allApps) {
      final key = app.executableName.toLowerCase();
      if (!state.suspendedExecutables.contains(key) || app.isProtected) {
        continue;
      }
      try {
        _controlService.setSuspended(
          executableName: app.executableName,
          pids: app.pids,
          suspend: false,
        );
      } catch (_) {}
    }
    if (!isClosed) {
      emit(
        state.copyWith(
          suspendedExecutables: const <String>{},
          statusMessage: strings.resumedAll,
        ),
      );
      _scheduleAutoDismiss();
    }
  }

  Future<void> killProcessTree(GroupedAppProcess app) async {
    try {
      await _processService.killProcessTree(
        executableName: app.executableName,
        pids: app.pids,
      );
      final key = app.executableName.toLowerCase();
      final nextEco = Set<String>.of(state.ecoQosExecutables)..remove(key);
      final nextSus = Set<String>.of(state.suspendedExecutables)..remove(key);
      emit(
        state.copyWith(
          ecoQosExecutables: nextEco,
          suspendedExecutables: nextSus,
          statusMessage: fillTemplate(strings.terminated, <String, String>{
            'app': app.executableName,
            'n': '${app.instanceCount}'
          }),
          errorMessage: null,
        ),
      );
      _scheduleAutoDismiss();
      await refreshNow();
    } catch (e) {
      emit(
        state.copyWith(
          errorMessage: e.toString(),
          statusMessage: null,
        ),
      );
      _scheduleAutoDismiss();
    }
  }

  Future<void> killByExecutableAndPids(
    String executableName,
    List<int> pids,
  ) async {
    try {
      await _processService.killProcessTree(
        executableName: executableName,
        pids: pids,
      );
      await refreshNow();
    } catch (_) {}
  }

  List<Map<String, dynamic>> getTop4AppsPayload() {
    final candidates = state.allApps
        .where((a) => !a.isProtected)
        .take(4)
        .map(
          (a) => <String, dynamic>{
            'executableName': a.executableName,
            'displayName': a.displayName,
            'ramMb': double.parse(a.totalRamMb.toStringAsFixed(1)),
            'cpuPercent': a.cpuPercent,
            'instanceCount': a.instanceCount,
            'pids': a.pids,
            'isBackground': a.isBackgroundOrTray,
          },
        )
        .toList();
    return candidates;
  }

  void notifyIpcReady() {
    _ipcService.onKillProcessRequested = killByExecutableAndPids;
  }

  @override
  Future<void> close() {
    _pollTimer?.cancel();
    _feedbackTimer?.cancel();
    return super.close();
  }
}
