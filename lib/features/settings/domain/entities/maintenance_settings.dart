import 'package:equatable/equatable.dart';

/// The three automatic jobs, and when the temp cleanup last ran.
///
/// Every one of them is off or on its own: a weekly cleanup that empties the
/// temp folders, a RAM trim when the machine goes idle, and the existing trim
/// when Focus Mode starts.
class MaintenanceSettings extends Equatable {
  const MaintenanceSettings({
    this.weeklyTempCleanupEnabled = false,
    this.lastTempCleanupAt,
    this.purgeRamOnIdleEnabled = false,
    this.purgeRamOnFocusModeStart = true,
  });

  /// Empties the user and Windows temp folders once a week. Nothing else is
  /// ever touched by the automatic run.
  final bool weeklyTempCleanupEnabled;

  /// When the weekly cleanup last finished. Null until it has run once.
  final DateTime? lastTempCleanupAt;

  /// Trims every process's working set once the machine has been idle for a
  /// while, with a cooldown so it cannot loop.
  final bool purgeRamOnIdleEnabled;

  /// The Focus Mode trim that already existed, surfaced here as well.
  final bool purgeRamOnFocusModeStart;

  MaintenanceSettings copyWith({
    bool? weeklyTempCleanupEnabled,
    DateTime? lastTempCleanupAt,
    bool clearLastTempCleanup = false,
    bool? purgeRamOnIdleEnabled,
    bool? purgeRamOnFocusModeStart,
  }) {
    return MaintenanceSettings(
      weeklyTempCleanupEnabled:
          weeklyTempCleanupEnabled ?? this.weeklyTempCleanupEnabled,
      lastTempCleanupAt: clearLastTempCleanup
          ? null
          : (lastTempCleanupAt ?? this.lastTempCleanupAt),
      purgeRamOnIdleEnabled:
          purgeRamOnIdleEnabled ?? this.purgeRamOnIdleEnabled,
      purgeRamOnFocusModeStart:
          purgeRamOnFocusModeStart ?? this.purgeRamOnFocusModeStart,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        weeklyTempCleanupEnabled,
        lastTempCleanupAt,
        purgeRamOnIdleEnabled,
        purgeRamOnFocusModeStart,
      ];
}
