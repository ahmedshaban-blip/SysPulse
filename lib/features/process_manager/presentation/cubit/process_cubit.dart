import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/ipc/multi_window_ipc_service.dart';
import '../../../../core/windows/win32_process_service.dart';
import 'process_state.dart';

class ProcessCubit extends Cubit<ProcessState> {
  ProcessCubit({
    required Win32ProcessService processService,
    required MultiWindowIpcService ipcService,
  })  : _processService = processService,
        _ipcService = ipcService,
        super(const ProcessState());

  final Win32ProcessService _processService;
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
      emit(
        state.copyWith(
          isLoading: false,
          allApps: snapshot.groupedApps,
          totalSystemCpuPercent: snapshot.totalSystemCpuPercent,
          totalProcessCount: snapshot.totalProcessCount,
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

  Future<void> killProcessTree(GroupedAppProcess app) async {
    try {
      await _processService.killProcessTree(
        executableName: app.executableName,
        pids: app.pids,
      );
      emit(
        state.copyWith(
          statusMessage:
              'Terminated ${app.executableName} tree (${app.instanceCount} processes).',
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
