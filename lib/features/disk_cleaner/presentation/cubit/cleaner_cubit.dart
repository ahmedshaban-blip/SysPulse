import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/windows/win32_disk_cleaner_service.dart';
import 'cleaner_state.dart';

class CleanerCubit extends Cubit<CleanerState> {
  CleanerCubit({required Win32DiskCleanerService cleanerService})
      : _cleanerService = cleanerService,
        super(const CleanerState());

  final Win32DiskCleanerService _cleanerService;

  void refreshDriveStats() {
    final stats = _cleanerService.getCDriveStats();
    emit(state.copyWith(driveStats: stats));
  }

  Future<void> scanDrive() async {
    if (state.isScanning) return;
    refreshDriveStats();
    emit(state.copyWith(isScanning: true));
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

  Future<void> cleanSelected() async {
    if (state.isCleaning) return;
    emit(state.copyWith(isCleaning: true));
    final report = await _cleanerService.cleanSelectedTargets(state.targets);
    final rescanned = await _cleanerService.scanAllTargets();
    if (isClosed) return;
    emit(
      state.copyWith(
        isCleaning: false,
        lastReport: report,
        targets: rescanned,
        driveStats: _cleanerService.getCDriveStats(),
      ),
    );
  }
}
