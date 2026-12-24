import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/l10n/l10n_fill.dart';
import '../../../../core/windows/protected_system_whitelist.dart';
import '../../../../core/windows/win32_power_plan_service.dart';
import '../../../process_manager/presentation/cubit/process_cubit.dart';
import '../../../ram_optimizer/presentation/cubit/optimizer_cubit.dart';
import '../l10n/focus_strings.dart';
import '../l10n/focus_strings_en.dart';
import 'focus_mode_state.dart';

class FocusModeCubit extends Cubit<FocusModeState> {
  FocusModeCubit({
    required SharedPreferences prefs,
    required Win32PowerPlanService powerPlanService,
    this.strings = englishFocusStrings,
  })  : _prefs = prefs,
        _powerPlanService = powerPlanService,
        super(
          FocusModeState(
            targetExecutables: prefs.getStringList(_targetsKey) ??
                const <String>[
                  'brave.exe',
                  'chrome.exe',
                  'discord.exe',
                  'spotify.exe',
                  'onedrive.exe',
                ],
            useSuspendMode: prefs.getBool(_useSuspendKey) ?? true,
            purgeRamOnActivate: prefs.getBool(_purgeRamKey) ?? true,
            switchPowerPlanOnActivate: prefs.getBool(_switchPlanKey) ?? true,
            targetPowerPlanGuid: prefs.getString(_targetPlanKey) ?? '',
          ),
        );

  /// The words its status lines are built from; the view sets the language.
  FocusStrings strings;

  void setStrings(FocusStrings next) => strings = next;

  static const String _targetsKey = 'syspulse_focus_targets_v1';
  static const String _useSuspendKey = 'syspulse_focus_use_suspend_v1';
  static const String _purgeRamKey = 'syspulse_focus_purge_ram_v1';
  static const String _switchPlanKey = 'syspulse_focus_switch_plan_v1';
  static const String _targetPlanKey = 'syspulse_focus_target_plan_v1';

  final SharedPreferences _prefs;
  final Win32PowerPlanService _powerPlanService;
  Timer? _statusTimer;

  Future<void> toggleFocusMode() async {
    if (state.isTransitioning) return;
    if (state.isActive) {
      await deactivateFocusMode();
    } else {
      await activateFocusMode();
    }
  }

  Future<void> activateFocusMode() async {
    emit(state.copyWith(isTransitioning: true, clearStatus: true));
    final processCubit = sl<ProcessCubit>();
    final optimizerCubit = sl<OptimizerCubit>();

    // 1. Freeze or EcoQoS-throttle configured background apps
    final affected = <String>[];
    for (final exe in state.targetExecutables) {
      final normalized = ProtectedSystemWhitelist.normalize(exe);
      if (ProtectedSystemWhitelist.isProtected(normalized)) continue;

      bool ok = false;
      if (state.useSuspendMode) {
        ok = processCubit.setSuspendedByName(normalized, suspend: true);
      } else {
        final matches = processCubit.state.allApps
            .where((a) => a.executableName.toLowerCase() == normalized)
            .toList();
        if (matches.isNotEmpty) {
          ok = processCubit.applyThrottleToApp(matches.first, useEcoQos: true);
        }
      }
      if (ok) affected.add(normalized);
    }

    // 2. Purge RAM working sets if enabled
    double freedMb = 0.0;
    if (state.purgeRamOnActivate) {
      final purge = await optimizerCubit.purgeRamNow();
      freedMb = purge?.freedMb ?? 0.0;
    }

    // 3. Snapshot current Power Plan and switch to target (or High Performance)
    String? prevGuid;
    if (state.switchPowerPlanOnActivate) {
      final plans = await _powerPlanService.listPowerPlans();
      final activePlans = plans.where((p) => p.isActive).toList();
      prevGuid = activePlans.isNotEmpty ? activePlans.first.guid : null;

      if (state.targetPowerPlanGuid.isNotEmpty) {
        await _powerPlanService.setActivePowerPlan(state.targetPowerPlanGuid);
      } else {
        await _powerPlanService.ensureAndActivatePreset(
          PowerPlanCategory.highPerformance,
        );
      }
      await optimizerCubit.refreshPowerPlans();
    }

    if (isClosed) return;
    emit(
      state.copyWith(
        isActive: true,
        isTransitioning: false,
        activeAffectedApps: affected,
        previousPowerPlanGuid: prevGuid,
        lastRamFreedMb: freedMb,
        statusMessage: fillTemplate(strings.onLine, <String, String>{
          'apps': '${affected.length}',
          'method': state.useSuspendMode
              ? strings.methodSuspend
              : strings.methodThrottled,
          'mb': freedMb.toStringAsFixed(0),
        }),
      ),
    );
    _scheduleStatusDismiss();
  }

  Future<void> deactivateFocusMode() async {
    emit(state.copyWith(isTransitioning: true, clearStatus: true));
    final processCubit = sl<ProcessCubit>();
    final optimizerCubit = sl<OptimizerCubit>();
    final restoredCount = state.activeAffectedApps.length;

    // 1. Restore suspended or throttled apps
    for (final exe in state.activeAffectedApps) {
      if (state.useSuspendMode) {
        processCubit.setSuspendedByName(exe, suspend: false);
      } else {
        final matches = processCubit.state.allApps
            .where((a) => a.executableName.toLowerCase() == exe)
            .toList();
        if (matches.isNotEmpty && processCubit.state.isEcoQos(exe)) {
          await processCubit.toggleEcoQos(matches.first);
        }
      }
    }

    // 2. Restore original Windows Power Plan
    final prevGuid = state.previousPowerPlanGuid;
    if (prevGuid != null && prevGuid.isNotEmpty) {
      await _powerPlanService.setActivePowerPlan(prevGuid);
      await optimizerCubit.refreshPowerPlans();
    }

    if (isClosed) return;
    emit(
      state.copyWith(
        isActive: false,
        isTransitioning: false,
        activeAffectedApps: const <String>[],
        clearPreviousPlan: true,
        statusMessage: fillTemplate(strings.offLine, <String, String>{
          'n': '$restoredCount',
        }),
      ),
    );
    _scheduleStatusDismiss();
  }

  Future<void> addTargetExecutable(String rawExe) async {
    var normalized = ProtectedSystemWhitelist.normalize(rawExe);
    if (normalized.isEmpty) return;
    if (!normalized.endsWith('.exe')) {
      normalized = '$normalized.exe';
    }
    if (ProtectedSystemWhitelist.isProtected(normalized)) {
      emit(
        state.copyWith(
          statusMessage: fillTemplate(strings.protectedGuard, <String, String>{
            'app': normalized,
          }),
        ),
      );
      _scheduleStatusDismiss();
      return;
    }
    if (state.targetExecutables.contains(normalized)) return;

    final updated = <String>[...state.targetExecutables, normalized];
    await _prefs.setStringList(_targetsKey, updated);
    emit(state.copyWith(targetExecutables: updated));
  }

  Future<void> removeTargetExecutable(String exe) async {
    final updated =
        state.targetExecutables.where((e) => e != exe.toLowerCase()).toList();
    await _prefs.setStringList(_targetsKey, updated);
    emit(state.copyWith(targetExecutables: updated));
  }

  Future<void> setUseSuspendMode(bool suspendMode) async {
    await _prefs.setBool(_useSuspendKey, suspendMode);
    emit(state.copyWith(useSuspendMode: suspendMode));
  }

  Future<void> setPurgeRamOnActivate(bool value) async {
    await _prefs.setBool(_purgeRamKey, value);
    emit(state.copyWith(purgeRamOnActivate: value));
  }

  Future<void> setSwitchPowerPlanOnActivate(bool value) async {
    await _prefs.setBool(_switchPlanKey, value);
    emit(state.copyWith(switchPowerPlanOnActivate: value));
  }

  Future<void> setTargetPowerPlanGuid(String guid) async {
    await _prefs.setString(_targetPlanKey, guid);
    emit(state.copyWith(targetPowerPlanGuid: guid));
  }

  void _scheduleStatusDismiss() {
    _statusTimer?.cancel();
    _statusTimer = Timer(const Duration(seconds: 4), () {
      if (!isClosed) {
        emit(state.copyWith(clearStatus: true));
      }
    });
  }

  @override
  Future<void> close() {
    _statusTimer?.cancel();
    return super.close();
  }
}
