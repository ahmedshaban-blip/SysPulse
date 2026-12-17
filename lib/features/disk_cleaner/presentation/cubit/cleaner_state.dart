import 'package:equatable/equatable.dart';

import '../../../../core/windows/win32_disk_cleaner_service.dart';

class CleanerState extends Equatable {
  const CleanerState({
    this.driveStats = const DriveSpaceStats(
      totalBytes: 0,
      freeBytes: 0,
      usedBytes: 0,
    ),
    this.targets = const <CleanupTargetItem>[],
    this.isScanning = false,
    this.isCleaning = false,
    this.lastReport,
    this.showReportBanner = false,
  });

  final DriveSpaceStats driveStats;
  final List<CleanupTargetItem> targets;
  final bool isScanning;
  final bool isCleaning;
  final DiskCleanupReport? lastReport;
  final bool showReportBanner;

  List<CleanupTargetItem> get systemJunkTargets =>
      targets.where((t) => !t.isLeftoverFolder).toList();

  List<CleanupTargetItem> get leftoverTargets =>
      targets.where((t) => t.isLeftoverFolder).toList();

  int get selectedReclaimableBytes => targets
      .where((t) => t.isSelected)
      .fold<int>(0, (sum, t) => sum + t.sizeBytes);

  double get selectedReclaimableMb =>
      selectedReclaimableBytes / (1024 * 1024);

  CleanerState copyWith({
    DriveSpaceStats? driveStats,
    List<CleanupTargetItem>? targets,
    bool? isScanning,
    bool? isCleaning,
    DiskCleanupReport? lastReport,
    bool? showReportBanner,
  }) {
    return CleanerState(
      driveStats: driveStats ?? this.driveStats,
      targets: targets ?? this.targets,
      isScanning: isScanning ?? this.isScanning,
      isCleaning: isCleaning ?? this.isCleaning,
      lastReport: lastReport ?? this.lastReport,
      showReportBanner: showReportBanner ?? this.showReportBanner,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        driveStats,
        targets,
        isScanning,
        isCleaning,
        lastReport,
        showReportBanner,
      ];
}
