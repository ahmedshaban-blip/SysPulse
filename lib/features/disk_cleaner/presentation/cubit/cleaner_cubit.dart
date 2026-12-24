import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/windows/win32_disk_cleaner_service.dart';
import '../../../../core/windows/win32_large_file_hunter_service.dart';
import 'cleaner_state.dart';
import '../../../../core/l10n/l10n_fill.dart';
import '../l10n/cleaner_strings.dart';
import '../l10n/cleaner_strings_en.dart';

class CleanerCubit extends Cubit<CleanerState> {
  CleanerCubit({
    required Win32DiskCleanerService cleanerService,
    required Win32LargeFileHunterService hunterService,
    this.strings = englishCleanerStrings,
  })  : _cleanerService = cleanerService,
        _hunterService = hunterService,
        super(const CleanerState());

  final Win32DiskCleanerService _cleanerService;
  final Win32LargeFileHunterService _hunterService;

  /// The words its messages are built from; the view sets the language.
  CleanerStrings strings;

  void setStrings(CleanerStrings next) {
    strings = next;
    _cleanerService.strings = next;
  }

  Timer? _bannerDismissTimer;
  Timer? _hunterFeedbackTimer;

  void selectSubTab(DiskCleanerSubTab tab) {
    emit(state.copyWith(activeSubTab: tab));
  }

  void setMinHuntSizeMb(int mb) {
    emit(state.copyWith(minHuntSizeMb: mb));
  }

  void setMaxHuntResults(int count) {
    emit(state.copyWith(maxHuntResults: count));
  }

  void refreshDriveStats() {
    final stats = _cleanerService.getCDriveStats();
    emit(state.copyWith(driveStats: stats));
  }

  Future<void> scanDrive() async {
    if (state.isScanning) return;
    refreshDriveStats();
    emit(state.copyWith(isScanning: true, showReportBanner: false));
    final scanned = await _cleanerService.scanAllTargets();
    if (isClosed) return;
    emit(
      state.copyWith(
        isScanning: false,
        targets: scanned,
        driveStats: _cleanerService.getCDriveStats(),
      ),
    );
  }

  Future<void> huntLargeItems() async {
    if (state.isHunting) return;
    emit(state.copyWith(isHunting: true, clearHunterFeedback: true));
    final report = await _hunterService.huntLargeItems(
      minSizeMb: state.minHuntSizeMb,
      maxResults: state.maxHuntResults,
    );
    if (isClosed) return;
    emit(
      state.copyWith(
        isHunting: false,
        huntReport: report,
        driveStats: _cleanerService.getCDriveStats(),
      ),
    );
  }

  Future<void> revealLargeItem(LargeStorageItem item) async {
    await _hunterService.revealInExplorer(item.fullPath);
  }

  Future<void> deleteLargeItem(LargeStorageItem item) async {
    final deleted = await _hunterService.deleteItemSafely(item);
    if (isClosed) return;

    LargeHuntReport? nextReport = state.huntReport;
    if (deleted && nextReport != null) {
      nextReport = LargeHuntReport(
        largestFiles: nextReport.largestFiles
            .where((f) => f.fullPath != item.fullPath)
            .toList(),
        largestFolders: nextReport.largestFolders
            .where((f) => f.fullPath != item.fullPath)
            .toList(),
        scannedFilesCount: nextReport.scannedFilesCount,
      );
    }

    emit(
      state.copyWith(
        huntReport: nextReport,
        driveStats: _cleanerService.getCDriveStats(),
        hunterFeedbackMessage: deleted
            ? fillTemplate(strings.deleted,
                <String, String>{'name': item.name, 'size': item.formattedSize})
            : fillTemplate(
                strings.deleteFailed, <String, String>{'name': item.name}),
      ),
    );

    _hunterFeedbackTimer?.cancel();
    _hunterFeedbackTimer = Timer(const Duration(seconds: 4), () {
      if (!isClosed) {
        emit(state.copyWith(clearHunterFeedback: true));
      }
    });
  }

  void toggleTargetSelection(String id, bool selected) {
    final updated = state.targets
        .map((t) => t.id == id ? t.copyWith(isSelected: selected) : t)
        .toList();
    emit(state.copyWith(targets: updated));
  }

  void selectAllSafe() {
    final updated = state.targets
        .map(
          (t) => t.copyWith(
            isSelected: t.riskLevel == CleanupRiskLevel.safe,
          ),
        )
        .toList();
    emit(state.copyWith(targets: updated));
  }

  void dismissReportBanner() {
    _bannerDismissTimer?.cancel();
    if (!isClosed) {
      emit(state.copyWith(showReportBanner: false));
    }
  }

  Future<void> cleanSelected() async {
    if (state.isCleaning) return;
    emit(state.copyWith(isCleaning: true));
    final report = await _cleanerService.cleanSelectedTargets(state.targets);
    if (isClosed) return;

    final updatedTargets = state.targets
        .where((t) => !(t.isSelected && t.isLeftoverFolder))
        .map(
          (t) => t.isSelected
              ? t.copyWith(sizeBytes: 0, fileCount: 0, isSelected: false)
              : t,
        )
        .toList();

    emit(
      state.copyWith(
        isCleaning: false,
        lastReport: report,
        showReportBanner: true,
        targets: updatedTargets,
        driveStats: _cleanerService.getCDriveStats(),
      ),
    );

    _bannerDismissTimer?.cancel();
    _bannerDismissTimer = Timer(const Duration(seconds: 4), () {
      if (!isClosed) {
        emit(state.copyWith(showReportBanner: false));
      }
    });
  }

  @override
  Future<void> close() {
    _bannerDismissTimer?.cancel();
    _hunterFeedbackTimer?.cancel();
    return super.close();
  }
}
