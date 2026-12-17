import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/windows/win32_disk_cleaner_service.dart';
import 'cleaner_state.dart';

class CleanerCubit extends Cubit<CleanerState> {
  CleanerCubit({required Win32DiskCleanerService cleanerService})
      : _cleanerService = cleanerService,
        super(const CleanerState());

  final Win32DiskCleanerService _cleanerService;
  Timer? _bannerDismissTimer;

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

    // Immediately zero out cleaned targets instead of triggering a slow rescan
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
    return super.close();
  }
}
