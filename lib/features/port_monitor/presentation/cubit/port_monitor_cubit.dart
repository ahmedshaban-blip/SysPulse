import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/windows/win32_port_monitor_service.dart';
import 'port_monitor_state.dart';

class PortMonitorCubit extends Cubit<PortMonitorState> {
  PortMonitorCubit({required Win32PortMonitorService portService})
      : _portService = portService,
        super(const PortMonitorState());

  final Win32PortMonitorService _portService;
  Timer? _feedbackTimer;

  Future<void> refreshPorts() async {
    if (state.isLoading) return;
    emit(state.copyWith(isLoading: true));
    final items = await _portService.captureConnections();
    if (isClosed) return;
    emit(state.copyWith(isLoading: false, connections: items));
  }

  void setSearchQuery(String query) {
    emit(state.copyWith(searchQuery: query, clearFeedback: true));
  }

  void setFilterMode(PortFilterMode mode) {
    emit(state.copyWith(filterMode: mode, clearFeedback: true));
  }

  Future<void> killPortOwner(PortConnectionEntry entry) async {
    try {
      await _portService.killPortOwner(entry);
      emit(
        state.copyWith(
          statusMessage:
              'Freed port :${entry.localPort} by terminating ${entry.executableName} (PID ${entry.pid}).',
          errorMessage: null,
        ),
      );
      _scheduleAutoDismiss();
      await refreshPorts();
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString(), statusMessage: null));
      _scheduleAutoDismiss();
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

  @override
  Future<void> close() {
    _feedbackTimer?.cancel();
    return super.close();
  }
}
