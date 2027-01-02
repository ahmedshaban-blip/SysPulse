part of 'settings_cubit.dart';

/// Scheduled maintenance: the weekly temp cleanup, the idle RAM trim, and the
/// Focus Mode trim that already existed, all on the same screen.
extension SettingsCubitMaintenance on SettingsCubit {
  Future<void> setWeeklyTempCleanupEnabled(bool value) => _apply(
        state.snapshot.copyWith(
          maintenance: state.maintenance.copyWith(
            weeklyTempCleanupEnabled: value,
          ),
        ),
        message: value ? strings.weeklyCleanupOn : strings.weeklyCleanupOff,
      );

  /// Called by the maintenance service when a weekly run finishes, so the next
  /// one is a week away and the screen can say when it last ran.
  Future<void> recordTempCleanup(DateTime at) => _apply(
        state.snapshot.copyWith(
          maintenance: state.maintenance.copyWith(lastTempCleanupAt: at),
        ),
      );

  Future<void> setPurgeRamOnIdleEnabled(bool value) => _apply(
        state.snapshot.copyWith(
          maintenance: state.maintenance.copyWith(
            purgeRamOnIdleEnabled: value,
          ),
        ),
        message: value ? strings.idlePurgeOn : strings.idlePurgeOff,
      );

  Future<void> setPurgeRamOnFocusModeStart(bool value) async {
    await _apply(
      state.snapshot.copyWith(
        maintenance: state.maintenance.copyWith(
          purgeRamOnFocusModeStart: value,
        ),
      ),
      message: value ? strings.focusPurgeOn : strings.focusPurgeOff,
    );
    onPurgeRamOnFocusModeStartChanged?.call(value);
  }
}
