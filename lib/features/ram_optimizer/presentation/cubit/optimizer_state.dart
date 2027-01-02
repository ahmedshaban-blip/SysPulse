import 'package:equatable/equatable.dart';

import '../../../../core/windows/network_speed.dart';
import '../../../../core/windows/win32_power_plan_service.dart';
import '../../../../core/windows/win32_ram_service.dart';

class CpuThrottleLogEntry extends Equatable {
  const CpuThrottleLogEntry({
    required this.executableName,
    required this.cpuPercent,
    required this.modeLabel,
    required this.timestamp,
  });

  final String executableName;
  final double cpuPercent;
  final String modeLabel;
  final DateTime timestamp;

  @override
  List<Object?> get props =>
      <Object?>[executableName, cpuPercent, modeLabel, timestamp];
}

class OptimizerState extends Equatable {
  const OptimizerState({
    this.memoryStats = const SystemMemoryStats(
      totalPhysicalBytes: 0,
      availablePhysicalBytes: 0,
      usedPhysicalBytes: 0,
      usedPercent: 0,
    ),
    this.cpuPercent = 0.0,
    this.networkSpeed = const NetworkSpeedStats(),
    this.ramHistory = const <double>[],
    this.cpuHistory = const <double>[],
    this.isPurging = false,
    this.lastPurgeResult,
    this.showPurgeBanner = false,
    this.autoCleanEnabled = false,
    this.autoCleanThresholdPercent = 75,
    this.autoCleanSustainedSeconds = 10,
    this.consecutiveHighSeconds = 0,
    // CPU Spike Auto-Throttle (ProBalance-style)
    this.cpuGuardEnabled = false,
    this.cpuSpikeThresholdPercent = 25,
    this.cpuSpikeSustainedSeconds = 10,
    this.cpuGuardBackgroundOnly = true,
    this.cpuGuardUseEcoQos = true,
    this.cpuGuardLogs = const <CpuThrottleLogEntry>[],
    // Windows Power Plan Switcher
    this.powerPlans = const <WindowsPowerPlan>[],
    this.isSwitchingPowerPlan = false,
    this.powerPlanBannerMessage,
  });

  final SystemMemoryStats memoryStats;
  final double cpuPercent;

  /// What the machine moved over the wire in the last sampling window.
  final NetworkSpeedStats networkSpeed;
  final List<double> ramHistory;
  final List<double> cpuHistory;
  final bool isPurging;
  final RamPurgeResult? lastPurgeResult;
  final bool showPurgeBanner;
  final bool autoCleanEnabled;
  final int autoCleanThresholdPercent;
  final int autoCleanSustainedSeconds;
  final int consecutiveHighSeconds;

  // CPU Spike Auto-Throttle
  final bool cpuGuardEnabled;
  final int cpuSpikeThresholdPercent;
  final int cpuSpikeSustainedSeconds;
  final bool cpuGuardBackgroundOnly;
  final bool cpuGuardUseEcoQos;
  final List<CpuThrottleLogEntry> cpuGuardLogs;

  // Power Plan Switcher
  final List<WindowsPowerPlan> powerPlans;
  final bool isSwitchingPowerPlan;
  final String? powerPlanBannerMessage;

  WindowsPowerPlan? get activePowerPlan {
    for (final plan in powerPlans) {
      if (plan.isActive) return plan;
    }
    return null;
  }

  OptimizerState copyWith({
    SystemMemoryStats? memoryStats,
    double? cpuPercent,
    NetworkSpeedStats? networkSpeed,
    List<double>? ramHistory,
    List<double>? cpuHistory,
    bool? isPurging,
    RamPurgeResult? lastPurgeResult,
    bool? showPurgeBanner,
    bool? autoCleanEnabled,
    int? autoCleanThresholdPercent,
    int? autoCleanSustainedSeconds,
    int? consecutiveHighSeconds,
    bool? cpuGuardEnabled,
    int? cpuSpikeThresholdPercent,
    int? cpuSpikeSustainedSeconds,
    bool? cpuGuardBackgroundOnly,
    bool? cpuGuardUseEcoQos,
    List<CpuThrottleLogEntry>? cpuGuardLogs,
    List<WindowsPowerPlan>? powerPlans,
    bool? isSwitchingPowerPlan,
    String? powerPlanBannerMessage,
    bool clearPowerPlanBanner = false,
  }) {
    return OptimizerState(
      memoryStats: memoryStats ?? this.memoryStats,
      cpuPercent: cpuPercent ?? this.cpuPercent,
      networkSpeed: networkSpeed ?? this.networkSpeed,
      ramHistory: ramHistory ?? this.ramHistory,
      cpuHistory: cpuHistory ?? this.cpuHistory,
      isPurging: isPurging ?? this.isPurging,
      lastPurgeResult: lastPurgeResult ?? this.lastPurgeResult,
      showPurgeBanner: showPurgeBanner ?? this.showPurgeBanner,
      autoCleanEnabled: autoCleanEnabled ?? this.autoCleanEnabled,
      autoCleanThresholdPercent:
          autoCleanThresholdPercent ?? this.autoCleanThresholdPercent,
      autoCleanSustainedSeconds:
          autoCleanSustainedSeconds ?? this.autoCleanSustainedSeconds,
      consecutiveHighSeconds:
          consecutiveHighSeconds ?? this.consecutiveHighSeconds,
      cpuGuardEnabled: cpuGuardEnabled ?? this.cpuGuardEnabled,
      cpuSpikeThresholdPercent:
          cpuSpikeThresholdPercent ?? this.cpuSpikeThresholdPercent,
      cpuSpikeSustainedSeconds:
          cpuSpikeSustainedSeconds ?? this.cpuSpikeSustainedSeconds,
      cpuGuardBackgroundOnly:
          cpuGuardBackgroundOnly ?? this.cpuGuardBackgroundOnly,
      cpuGuardUseEcoQos: cpuGuardUseEcoQos ?? this.cpuGuardUseEcoQos,
      cpuGuardLogs: cpuGuardLogs ?? this.cpuGuardLogs,
      powerPlans: powerPlans ?? this.powerPlans,
      isSwitchingPowerPlan: isSwitchingPowerPlan ?? this.isSwitchingPowerPlan,
      powerPlanBannerMessage: clearPowerPlanBanner
          ? null
          : (powerPlanBannerMessage ?? this.powerPlanBannerMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        memoryStats,
        cpuPercent,
        networkSpeed,
        ramHistory,
        cpuHistory,
        isPurging,
        lastPurgeResult,
        showPurgeBanner,
        autoCleanEnabled,
        autoCleanThresholdPercent,
        autoCleanSustainedSeconds,
        consecutiveHighSeconds,
        cpuGuardEnabled,
        cpuSpikeThresholdPercent,
        cpuSpikeSustainedSeconds,
        cpuGuardBackgroundOnly,
        cpuGuardUseEcoQos,
        cpuGuardLogs,
        powerPlans,
        isSwitchingPowerPlan,
        powerPlanBannerMessage,
      ];
}
