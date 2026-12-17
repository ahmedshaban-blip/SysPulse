import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/windows/win32_app_blocker_service.dart';
import '../../../../core/windows/win32_privilege_service.dart';
import 'blocker_state.dart';

class BlockerCubit extends Cubit<BlockerState> {
  BlockerCubit({required Win32AppBlockerService blockerService})
      : _blockerService = blockerService,
        super(const BlockerState());

  final Win32AppBlockerService _blockerService;
  Timer? _feedbackTimer;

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

  Future<void> initialize() async {
    final isElevated = sl<Win32PrivilegeService>().isElevated();
    _blockerService.startWatchdog(
      onBlocked: () {
        if (!isClosed) {
          emit(
            state.copyWith(
              rules: _blockerService.loadRules(),
              logs: _blockerService.logs,
            ),
          );
        }
      },
    );

    final startup = await _blockerService.listStartupAndTasks();
    if (isClosed) return;

    emit(
      state.copyWith(
        isLoading: false,
        rules: _blockerService.loadRules(),
        logs: _blockerService.logs,
        startupItems: startup,
        isWatchdogEnabled: _blockerService.isWatchdogEnabled,
        isAdminElevated: isElevated,
      ),
    );
  }

  Future<void> addBlockedExecutable(
    String executableName, {
    bool enableIfeo = false,
  }) async {
    if (executableName.trim().isEmpty) return;
    try {
      await _blockerService.addBlockedApp(
        executableName,
        enableIfeo: enableIfeo,
      );
      emit(
        state.copyWith(
          rules: _blockerService.loadRules(),
          logs: _blockerService.logs,
          statusMessage:
              'Added "$executableName" to Freeze & Blacklist Watchdog.',
          errorMessage: null,
        ),
      );
      _scheduleAutoDismiss();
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

  Future<void> removeBlockedExecutable(String executableName) async {
    await _blockerService.removeBlockedApp(executableName);
    emit(
      state.copyWith(
        rules: _blockerService.loadRules(),
        logs: _blockerService.logs,
        statusMessage: 'Unblocked "$executableName".',
        errorMessage: null,
      ),
    );
    _scheduleAutoDismiss();
  }

  Future<void> toggleIfeoLock(String executableName, bool lock) async {
    final ok = await _blockerService.toggleIfeoForApp(executableName, lock);
    if (!ok) {
      emit(
        state.copyWith(
          errorMessage:
              'IFEO Registry Lock requires Administrator privileges. Elevate SysPulse to lock HKLM Image File Execution Options.',
          statusMessage: null,
        ),
      );
      _scheduleAutoDismiss();
      return;
    }
    emit(
      state.copyWith(
        rules: _blockerService.loadRules(),
        logs: _blockerService.logs,
        statusMessage: lock
            ? 'IFEO Kernel Lock enabled for $executableName.'
            : 'IFEO Kernel Lock removed for $executableName.',
        errorMessage: null,
      ),
    );
    _scheduleAutoDismiss();
  }

  Future<void> toggleWatchdog(bool enabled) async {
    await _blockerService.setWatchdogEnabled(enabled);
    emit(
      state.copyWith(
        isWatchdogEnabled: enabled,
        statusMessage: enabled
            ? 'Background Watchdog polling active (1.5s interval).'
            : 'Background Watchdog paused.',
        errorMessage: null,
      ),
    );
    _scheduleAutoDismiss();
  }

  Future<void> toggleStartupGuardItem(
    StartupGuardItem item,
    bool enable,
  ) async {
    final ok = await _blockerService.toggleStartupOrTask(item, enable);
    final updatedList = await _blockerService.listStartupAndTasks();
    if (isClosed) return;

    emit(
      state.copyWith(
        startupItems: updatedList,
        statusMessage: ok
            ? '${enable ? "Enabled" : "Disabled"} ${item.name} (${item.sourceType}).'
            : null,
        errorMessage: ok
            ? null
            : 'Could not modify ${item.name}. Administrator rights may be required.',
      ),
    );
    _scheduleAutoDismiss();
  }

  Future<void> refreshStartupItems() async {
    final updatedList = await _blockerService.listStartupAndTasks();
    if (!isClosed) {
      emit(state.copyWith(startupItems: updatedList, clearFeedback: true));
    }
  }

  Future<void> requestAdminElevation() async {
    await sl<Win32PrivilegeService>().requestAdminElevation();
  }

  @override
  Future<void> close() {
    _feedbackTimer?.cancel();
    return super.close();
  }
}
