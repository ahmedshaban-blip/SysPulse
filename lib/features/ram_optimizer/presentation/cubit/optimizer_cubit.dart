import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/ipc/multi_window_ipc_service.dart';
import '../../../../core/windows/win32_process_service.dart';
import '../../../../core/windows/win32_ram_service.dart';
import '../../../disk_cleaner/presentation/cubit/cleaner_cubit.dart';
import '../../../process_manager/presentation/cubit/process_cubit.dart';
import 'optimizer_state.dart';

class OptimizerCubit extends Cubit<OptimizerState> {
  OptimizerCubit({
    required Win32RamService ramService,
    required Win32ProcessService processService,
    required SharedPreferences prefs,
    required MultiWindowIpcService ipcService,
  })  : _ramService = ramService,
        _processService = processService,
        _prefs = prefs,
        _ipcService = ipcService,
        super(
          OptimizerState(
            autoCleanEnabled:
                prefs.getBool('syspulse_autoclean_enabled') ?? false,
            autoCleanThresholdPercent:
                prefs.getInt('syspulse_autoclean_threshold') ?? 75,
            autoCleanSustainedSeconds:
                prefs.getInt('syspulse_autoclean_seconds') ?? 10,
          ),
        );

  static const int _maxHistoryPoints = 40;

  final Win32RamService _ramService;
  final Win32ProcessService _processService;
  final SharedPreferences _prefs;
  final MultiWindowIpcService _ipcService;

  Timer? _telemetryTimer;
  Timer? _bannerDismissTimer;

  void startTelemetryStream() {
    _ipcService.onPurgeRamRequested = () {
      purgeRamNow();
    };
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

    if (!isClosed) {
      emit(
        state.copyWith(
          memoryStats: mem,
          cpuPercent: cpu,
          ramHistory: nextRamHistory,
          cpuHistory: nextCpuHistory,
          consecutiveHighSeconds: highSeconds,
        ),
      );
    }

    final cFreeGb = sl<CleanerCubit>().state.driveStats.freeGb;
    await _ipcService.broadcastTelemetry(<String, dynamic>{
      'cpuPercent': cpu,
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

  Future<void> setAutoCleanEnabled(bool enabled) async {
    await _prefs.setBool('syspulse_autoclean_enabled', enabled);
    emit(
      state.copyWith(
        autoCleanEnabled: enabled,
        consecutiveHighSeconds: 0,
      ),
    );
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

  @override
  Future<void> close() {
    _telemetryTimer?.cancel();
    _bannerDismissTimer?.cancel();
    return super.close();
  }
}
