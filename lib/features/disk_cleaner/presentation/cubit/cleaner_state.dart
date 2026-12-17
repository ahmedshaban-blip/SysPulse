import 'package:equatable/equatable.dart';

import '../../../../core/windows/win32_disk_cleaner_service.dart';
import '../../../../core/windows/win32_large_file_hunter_service.dart';

enum DiskCleanerSubTab { junkCleaner, largeFileHunter }

class CleanerState extends Equatable {
  const CleanerState({
    this.activeSubTab = DiskCleanerSubTab.junkCleaner,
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
    // Large File & Folder Hunter on C:
    this.minHuntSizeMb = 100,
    this.maxHuntResults = 20,
    this.isHunting = false,
    this.huntReport,
    this.hunterFeedbackMessage,
  });

  final DiskCleanerSubTab activeSubTab;
  final DriveSpaceStats driveStats;
  final List<CleanupTargetItem> targets;
  final bool isScanning;
  final bool isCleaning;
  final DiskCleanupReport? lastReport;
  final bool showReportBanner;

  final int minHuntSizeMb;
  final int maxHuntResults;
  final bool isHunting;
  final LargeHuntReport? huntReport;
  final String? hunterFeedbackMessage;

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
    DiskCleanerSubTab? activeSubTab,
    DriveSpaceStats? driveStats,
    List<CleanupTargetItem>? targets,
    bool? isScanning,
    bool? isCleaning,
    DiskCleanupReport? lastReport,
    bool? showReportBanner,
    int? minHuntSizeMb,
    int? maxHuntResults,
    bool? isHunting,
    LargeHuntReport? huntReport,
    String? hunterFeedbackMessage,
    bool clearHunterFeedback = false,
  }) {
    return CleanerState(
      activeSubTab: activeSubTab ?? this.activeSubTab,
      driveStats: driveStats ?? this.driveStats,
      targets: targets ?? this.targets,
      isScanning: isScanning ?? this.isScanning,
      isCleaning: isCleaning ?? this.isCleaning,
      lastReport: lastReport ?? this.lastReport,
      showReportBanner: showReportBanner ?? this.showReportBanner,
      minHuntSizeMb: minHuntSizeMb ?? this.minHuntSizeMb,
      maxHuntResults: maxHuntResults ?? this.maxHuntResults,
      isHunting: isHunting ?? this.isHunting,
      huntReport: huntReport ?? this.huntReport,
      hunterFeedbackMessage: clearHunterFeedback
          ? null
          : (hunterFeedbackMessage ?? this.hunterFeedbackMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        activeSubTab,
        driveStats,
        targets,
        isScanning,
        isCleaning,
        lastReport,
        showReportBanner,
        minHuntSizeMb,
        maxHuntResults,
        isHunting,
        huntReport,
        hunterFeedbackMessage,
      ];
}
