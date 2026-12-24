import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/windows/win32_app_blocker_service.dart';
import '../../../../core/windows/win32_privilege_service.dart';
import 'blocker_state.dart';
import '../../../../core/l10n/l10n_fill.dart';
import '../l10n/blocker_strings.dart';
import '../l10n/blocker_strings_en.dart';

class BlockerCubit extends Cubit<BlockerState> {
  BlockerCubit({
    required Win32AppBlockerService blockerService,
    this.strings = englishBlockerStrings,
  })  : _blockerService = blockerService,
        super(const BlockerState());

  final Win32AppBlockerService _blockerService;

  /// The words its messages are built from; the view sets the language.
  BlockerStrings strings;

  void setStrings(BlockerStrings next) => strings = next;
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
          statusMessage: fillTemplate(strings.added, <String, String>{
            'app': executableName,
          }),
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
        statusMessage: fillTemplate(strings.unblocked, <String, String>{
          'app': executableName,
        }),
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
          errorMessage: strings.ifeoNeedsAdmin,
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
        statusMessage: fillTemplate(
          lock ? strings.ifeoOn : strings.ifeoOff,
          <String, String>{'app': executableName},
        ),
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
        statusMessage: enabled ? strings.watchdogOn : strings.watchdogOff,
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
            ? fillTemplate(
                strings.startupToggled,
                <String, String>{
                  'state': enable ? strings.enabled : strings.disabled,
                  'name': item.name,
                  'source': item.sourceType,
                },
              )
            : null,
        errorMessage: ok
            ? null
            : fillTemplate(strings.startupChangeFailed, <String, String>{
                'name': item.name,
              }),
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
