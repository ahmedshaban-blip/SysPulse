import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/l10n_fill.dart';
import '../../../../core/windows/win32_port_monitor_service.dart';
import '../l10n/port_strings.dart';
import '../l10n/port_strings_en.dart';
import 'port_monitor_state.dart';

class PortMonitorCubit extends Cubit<PortMonitorState> {
  PortMonitorCubit({
    required Win32PortMonitorService portService,
    this.strings = englishPortStrings,
  })  : _portService = portService,
        super(const PortMonitorState());

  final Win32PortMonitorService _portService;

  /// The words its status line is built from; the view sets the language.
  PortStrings strings;

  void setStrings(PortStrings next) => strings = next;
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
          statusMessage: fillTemplate(strings.freedPort, <String, String>{
            'port': '${entry.localPort}',
            'app': entry.executableName,
            'pid': '${entry.pid}',
          }),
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
