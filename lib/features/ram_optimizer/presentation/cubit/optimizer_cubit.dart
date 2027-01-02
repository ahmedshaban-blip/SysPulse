import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/ipc/multi_window_ipc_service.dart';
import '../../../../core/windows/network_speed.dart';
import '../../../../core/windows/win32_network_service.dart';
import '../../../../core/windows/win32_power_plan_service.dart';
import '../../../../core/windows/win32_process_service.dart';
import '../../../../core/windows/win32_ram_service.dart';
import '../../../disk_cleaner/presentation/cubit/cleaner_cubit.dart';
import '../../../process_manager/presentation/cubit/process_cubit.dart';
import 'optimizer_state.dart';
import '../../../../core/l10n/l10n_fill.dart';
import '../l10n/optimizer_strings.dart';
import '../l10n/optimizer_strings_en.dart';

class OptimizerCubit extends Cubit<OptimizerState> {
  OptimizerCubit({
    this.strings = englishOptimizerStrings,
    required Win32RamService ramService,
    required Win32ProcessService processService,
    required Win32PowerPlanService powerPlanService,
    required SharedPreferences prefs,
    required MultiWindowIpcService ipcService,
    NetworkSpeedSampler? networkSampler,
  })  : _ramService = ramService,
        _processService = processService,
        _powerPlanService = powerPlanService,
        _prefs = prefs,
        _ipcService = ipcService,
        _networkSampler = networkSampler ?? NetworkSpeedSampler(),
        super(
          OptimizerState(
            autoCleanEnabled:
                prefs.getBool('syspulse_autoclean_enabled') ?? false,
            autoCleanThresholdPercent:
                prefs.getInt('syspulse_autoclean_threshold') ?? 75,
            autoCleanSustainedSeconds:
                prefs.getInt('syspulse_autoclean_seconds') ?? 10,
            cpuGuardEnabled:
                prefs.getBool('syspulse_cpuguard_enabled') ?? false,
            cpuSpikeThresholdPercent:
                prefs.getInt('syspulse_cpuguard_threshold') ?? 25,
            cpuSpikeSustainedSeconds:
                prefs.getInt('syspulse_cpuguard_seconds') ?? 10,
            cpuGuardBackgroundOnly:
                prefs.getBool('syspulse_cpuguard_bg_only') ?? true,
            cpuGuardUseEcoQos:
                prefs.getBool('syspulse_cpuguard_ecoqos') ?? true,
          ),
        );

  static const int _maxHistoryPoints = 40;

  final Win32RamService _ramService;
  final Win32ProcessService _processService;
  final Win32PowerPlanService _powerPlanService;
  final SharedPreferences _prefs;
  final MultiWindowIpcService _ipcService;

  /// Turns the interface counters into a speed on the same tick as the rest of
  /// the telemetry, so every surface shows the same numbers.
  final NetworkSpeedSampler _networkSampler;

  /// The words its messages are built from; the view sets the language.
  OptimizerStrings strings;

  void setStrings(OptimizerStrings next) => strings = next;

  final Map<String, int> _highCpuSecondsByExe = <String, int>{};

  Timer? _telemetryTimer;
  Timer? _bannerDismissTimer;
  Timer? _powerBannerTimer;

  void startTelemetryStream() {
    _ipcService.onPurgeRamRequested = () {
      purgeRamNow();
    };
    refreshPowerPlans();
    _telemetryTimer?.cancel();
    _sampleTelemetry();
    _telemetryTimer = Timer.periodic(
      const Duration(milliseconds: 1500),
      (_) => _sampleTelemetry(),
    );
  }

  void dismissPurgeBanner() {
    _bannerDismissTimer?.cancel();
    if (!isClosed) {
      emit(state.copyWith(showPurgeBanner: false));
    }
  }

  Future<void> _sampleTelemetry() async {
    final mem = _ramService.getMemoryStats();
    final processCubit = sl<ProcessCubit>();
    final cpu = processCubit.state.totalSystemCpuPercent;
    final NetworkSpeedStats net = _networkSampler.sample();

    final nextRamHistory = <double>[...state.ramHistory, mem.usedPercent];
    if (nextRamHistory.length > _maxHistoryPoints) {
      nextRamHistory.removeAt(0);
    }

    final nextCpuHistory = <double>[...state.cpuHistory, cpu];
    if (nextCpuHistory.length > _maxHistoryPoints) {
      nextCpuHistory.removeAt(0);
    }

    int highSeconds = state.consecutiveHighSeconds;
    if (state.autoCleanEnabled &&
        mem.usedPercent >= state.autoCleanThresholdPercent) {
      highSeconds += 2;
    } else {
      highSeconds = 0;
    }

    List<CpuThrottleLogEntry>? updatedLogs;
    if (state.cpuGuardEnabled) {
      updatedLogs = _evaluateCpuSpikeGuard(processCubit);
    } else if (_highCpuSecondsByExe.isNotEmpty) {
      _highCpuSecondsByExe.clear();
    }

    if (!isClosed) {
      emit(
        state.copyWith(
          memoryStats: mem,
          cpuPercent: cpu,
          networkSpeed: net,
          ramHistory: nextRamHistory,
          cpuHistory: nextCpuHistory,
          consecutiveHighSeconds: highSeconds,
          cpuGuardLogs: updatedLogs ?? state.cpuGuardLogs,
        ),
      );
    }

    final cFreeGb = sl<CleanerCubit>().state.driveStats.freeGb;
    await _ipcService.broadcastTelemetry(<String, dynamic>{
      'cpuPercent': cpu,
      'netDownBps': net.downloadBytesPerSec,
      'netUpBps': net.uploadBytesPerSec,
      'ramPercent': mem.usedPercent,
      'ramUsedGb': double.parse(mem.usedGb.toStringAsFixed(1)),
      'ramTotalGb': double.parse(mem.totalGb.toStringAsFixed(1)),
      'cFreeGb': double.parse(cFreeGb.toStringAsFixed(1)),
      'topApps': processCubit.getTop4AppsPayload(),
      'lastFreedMb': state.lastPurgeResult != null
          ? double.parse(state.lastPurgeResult!.freedMb.toStringAsFixed(1))
          : 0.0,
    });

    if (state.autoCleanEnabled &&
        !state.isPurging &&
        highSeconds >= state.autoCleanSustainedSeconds) {
      emit(state.copyWith(consecutiveHighSeconds: 0));
      await purgeRamNow();
    }
  }

  List<CpuThrottleLogEntry>? _evaluateCpuSpikeGuard(ProcessCubit processCubit) {
    final activeKeys = <String>{};
    List<CpuThrottleLogEntry>? nextLogs;

    for (final app in processCubit.state.allApps) {
      if (app.isProtected) continue;
      if (state.cpuGuardBackgroundOnly && !app.isBackgroundOrTray) continue;

      final key = app.executableName.toLowerCase();
      activeKeys.add(key);

      if (processCubit.state.isEcoQos(key) ||
          processCubit.state.isSuspended(key)) {
        _highCpuSecondsByExe.remove(key);
        continue;
      }

      if (app.cpuPercent >= state.cpuSpikeThresholdPercent) {
        final accumulated = (_highCpuSecondsByExe[key] ?? 0) + 2;
        if (accumulated >= state.cpuSpikeSustainedSeconds) {
          _highCpuSecondsByExe.remove(key);
          final throttled = processCubit.applyThrottleToApp(
            app,
            useEcoQos: state.cpuGuardUseEcoQos,
          );
          if (throttled) {
            nextLogs ??= List<CpuThrottleLogEntry>.of(state.cpuGuardLogs);
            nextLogs.insert(
              0,
              CpuThrottleLogEntry(
                executableName: app.executableName,
                cpuPercent: app.cpuPercent,
                modeLabel: state.cpuGuardUseEcoQos
                    ? strings.ecoIdle
                    : strings.belowNormal,
                timestamp: DateTime.now(),
              ),
            );
            if (nextLogs.length > 30) {
              nextLogs.removeLast();
            }
          }
        } else {
          _highCpuSecondsByExe[key] = accumulated;
        }
      } else {
        _highCpuSecondsByExe.remove(key);
      }
    }

    _highCpuSecondsByExe.removeWhere((k, _) => !activeKeys.contains(k));
    return nextLogs;
  }

  Future<RamPurgeResult?> purgeRamNow() async {
    if (state.isPurging) return null;
    emit(state.copyWith(isPurging: true));
    try {
      final result = await _ramService.purgeWorkingSets();
      final freshMem = _ramService.getMemoryStats();
      if (!isClosed) {
        emit(
          state.copyWith(
            isPurging: false,
            memoryStats: freshMem,
            lastPurgeResult: result,
            showPurgeBanner: true,
          ),
        );
        _bannerDismissTimer?.cancel();
        _bannerDismissTimer = Timer(const Duration(seconds: 4), () {
          if (!isClosed) {
            emit(state.copyWith(showPurgeBanner: false));
          }
        });
      }
      await _processService.captureGroupedSnapshot();
      return result;
    } catch (_) {
      if (!isClosed) {
        emit(state.copyWith(isPurging: false));
      }
      return null;
    }
  }

  // RAM Auto-Clean settings
  Future<void> setAutoCleanEnabled(bool enabled) async {
    await _prefs.setBool('syspulse_autoclean_enabled', enabled);
    emit(state.copyWith(autoCleanEnabled: enabled, consecutiveHighSeconds: 0));
  }

  Future<void> setAutoCleanThreshold(int percent) async {
    final clamped = percent.clamp(50, 95);
    await _prefs.setInt('syspulse_autoclean_threshold', clamped);
    emit(state.copyWith(autoCleanThresholdPercent: clamped));
  }

  Future<void> setAutoCleanSustainedSeconds(int seconds) async {
    final clamped = seconds.clamp(5, 60);
    await _prefs.setInt('syspulse_autoclean_seconds', clamped);
    emit(state.copyWith(autoCleanSustainedSeconds: clamped));
  }

  // CPU Spike Auto-Throttle settings
  Future<void> setCpuGuardEnabled(bool enabled) async {
    await _prefs.setBool('syspulse_cpuguard_enabled', enabled);
    _highCpuSecondsByExe.clear();
    emit(state.copyWith(cpuGuardEnabled: enabled));
  }

  Future<void> setCpuSpikeThreshold(int percent) async {
    final clamped = percent.clamp(15, 80);
    await _prefs.setInt('syspulse_cpuguard_threshold', clamped);
    emit(state.copyWith(cpuSpikeThresholdPercent: clamped));
  }

  Future<void> setCpuSpikeSustainedSeconds(int seconds) async {
    final clamped = seconds.clamp(5, 60);
    await _prefs.setInt('syspulse_cpuguard_seconds', clamped);
    emit(state.copyWith(cpuSpikeSustainedSeconds: clamped));
  }

  Future<void> setCpuGuardBackgroundOnly(bool backgroundOnly) async {
    await _prefs.setBool('syspulse_cpuguard_bg_only', backgroundOnly);
    _highCpuSecondsByExe.clear();
    emit(state.copyWith(cpuGuardBackgroundOnly: backgroundOnly));
  }

  Future<void> setCpuGuardUseEcoQos(bool useEcoQos) async {
    await _prefs.setBool('syspulse_cpuguard_ecoqos', useEcoQos);
    emit(state.copyWith(cpuGuardUseEcoQos: useEcoQos));
  }

  // Power Plan Switcher
  Future<void> refreshPowerPlans() async {
    final plans = await _powerPlanService.listPowerPlans();
    if (!isClosed) {
      emit(state.copyWith(powerPlans: plans));
    }
  }

  Future<void> switchPowerPlan(String guid, {String? displayName}) async {
    emit(state.copyWith(isSwitchingPowerPlan: true));
    final ok = await _powerPlanService.setActivePowerPlan(guid);
    final refreshed = await _powerPlanService.listPowerPlans();
    if (isClosed) return;

    final activePlans = refreshed.where((p) => p.isActive).toList();
    final resolvedName =
        displayName ?? (activePlans.isNotEmpty ? activePlans.first.name : guid);

    emit(
      state.copyWith(
        isSwitchingPowerPlan: false,
        powerPlans: refreshed,
        powerPlanBannerMessage: ok
            ? fillTemplate(
                strings.planSwitched, <String, String>{'name': resolvedName})
            : strings.planFailed,
      ),
    );
    _schedulePowerBannerDismiss();
  }

  Future<void> activatePowerPreset(PowerPlanCategory preset) async {
    emit(state.copyWith(isSwitchingPowerPlan: true));
    final ok = await _powerPlanService.ensureAndActivatePreset(preset);
    final refreshed = await _powerPlanService.listPowerPlans();
    if (isClosed) return;

    final activePlans = refreshed.where((p) => p.isActive).toList();
    final activeName =
        activePlans.isNotEmpty ? activePlans.first.name : preset.name;
    emit(
      state.copyWith(
        isSwitchingPowerPlan: false,
        powerPlans: refreshed,
        powerPlanBannerMessage: ok
            ? fillTemplate(
                strings.planActive, <String, String>{'name': activeName})
            : strings.planUnavailable,
      ),
    );
    _schedulePowerBannerDismiss();
  }

  void _schedulePowerBannerDismiss() {
    _powerBannerTimer?.cancel();
    _powerBannerTimer = Timer(const Duration(seconds: 4), () {
      if (!isClosed) {
        emit(state.copyWith(clearPowerPlanBanner: true));
      }
    });
  }

  @override
  Future<void> close() {
    _telemetryTimer?.cancel();
    _bannerDismissTimer?.cancel();
    _powerBannerTimer?.cancel();
    return super.close();
  }
}
