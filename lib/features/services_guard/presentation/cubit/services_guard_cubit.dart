import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/windows/win32_privilege_service.dart';
import '../../../../core/windows/win32_services_guard_service.dart';
import 'services_guard_state.dart';

class ServicesGuardCubit extends Cubit<ServicesGuardState> {
  ServicesGuardCubit({
    required Win32ServicesGuardService servicesGuardService,
    required Win32PrivilegeService privilegeService,
  })  : _service = servicesGuardService,
        _privilegeService = privilegeService,
        super(const ServicesGuardState());

  final Win32ServicesGuardService _service;
  final Win32PrivilegeService _privilegeService;
  Timer? _feedbackTimer;

  Future<void> refreshServices() async {
    if (state.isLoading) return;
    emit(
      state.copyWith(
        isLoading: true,
        isAdminElevated: _privilegeService.isElevated(),
      ),
    );
    final list = await _service.listSafeServices();
    if (isClosed) return;
    emit(state.copyWith(isLoading: false, services: list));
  }

  void setSearchQuery(String query) {
    emit(state.copyWith(searchQuery: query, clearFeedback: true));
  }

  void setFilterMode(ServiceFilterMode mode) {
    emit(state.copyWith(filterMode: mode, clearFeedback: true));
  }

  Future<void> toggleRunState(WindowsServiceEntry entry) async {
    emit(state.copyWith(busyServiceName: entry.serviceName, clearFeedback: true));
    final ok = entry.isRunning
        ? await _service.stopService(entry.serviceName)
        : await _service.startService(entry.serviceName);
    final refreshed = await _service.listSafeServices();
    if (isClosed) return;

    emit(
      state.copyWith(
        clearBusy: true,
        services: refreshed,
        statusMessage: ok
            ? '${entry.isRunning ? "Stopped" : "Started"} ${entry.displayName}.'
            : null,
        errorMessage: ok
            ? null
            : 'Administrator privileges required to modify "${entry.serviceName}". Click Elevate (UAC).',
      ),
    );
    _scheduleAutoDismiss();
  }

  Future<void> changeStartMode(WindowsServiceEntry entry, String mode) async {
    emit(state.copyWith(busyServiceName: entry.serviceName, clearFeedback: true));
    final ok = await _service.setStartMode(entry.serviceName, mode);
    final refreshed = await _service.listSafeServices();
    if (isClosed) return;

    emit(
      state.copyWith(
        clearBusy: true,
        services: refreshed,
        statusMessage: ok
            ? 'Set "${entry.displayName}" startup mode to $mode.'
            : null,
        errorMessage: ok
            ? null
            : 'Administrator privileges required to change startup mode for "${entry.serviceName}".',
      ),
    );
    _scheduleAutoDismiss();
  }

  Future<void> requestElevation() async {
    await _privilegeService.requestAdminElevation();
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
