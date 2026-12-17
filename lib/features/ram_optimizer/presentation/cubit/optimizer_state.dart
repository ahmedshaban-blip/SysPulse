import 'package:equatable/equatable.dart';

import '../../../../core/windows/win32_ram_service.dart';

class OptimizerState extends Equatable {
  const OptimizerState({
    this.memoryStats = const SystemMemoryStats(
      totalPhysicalBytes: 0,
      availablePhysicalBytes: 0,
      usedPhysicalBytes: 0,
      usedPercent: 0,
    ),
    this.cpuPercent = 0.0,
    this.ramHistory = const <double>[],
    this.cpuHistory = const <double>[],
    this.isPurging = false,
    this.lastPurgeResult,
    this.showPurgeBanner = false,
    this.autoCleanEnabled = false,
    this.autoCleanThresholdPercent = 75,
    this.autoCleanSustainedSeconds = 10,
    this.consecutiveHighSeconds = 0,
  });

  final SystemMemoryStats memoryStats;
  final double cpuPercent;
  final List<double> ramHistory;
  final List<double> cpuHistory;
  final bool isPurging;
  final RamPurgeResult? lastPurgeResult;
  final bool showPurgeBanner;
  final bool autoCleanEnabled;
  final int autoCleanThresholdPercent;
  final int autoCleanSustainedSeconds;
  final int consecutiveHighSeconds;

  OptimizerState copyWith({
    SystemMemoryStats? memoryStats,
    double? cpuPercent,
    List<double>? ramHistory,
    List<double>? cpuHistory,
    bool? isPurging,
    RamPurgeResult? lastPurgeResult,
    bool? showPurgeBanner,
    bool? autoCleanEnabled,
    int? autoCleanThresholdPercent,
    int? autoCleanSustainedSeconds,
    int? consecutiveHighSeconds,
  }) {
    return OptimizerState(
      memoryStats: memoryStats ?? this.memoryStats,
      cpuPercent: cpuPercent ?? this.cpuPercent,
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
    );
  }

  @override
  List<Object?> get props => <Object?>[
        memoryStats,
        cpuPercent,
        ramHistory,
        cpuHistory,
        isPurging,
        lastPurgeResult,
        showPurgeBanner,
        autoCleanEnabled,
        autoCleanThresholdPercent,
        autoCleanSustainedSeconds,
        consecutiveHighSeconds,
      ];
}
