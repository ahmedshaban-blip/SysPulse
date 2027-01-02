import 'package:equatable/equatable.dart';

import 'maintenance_interval.dart';

/// The three automatic jobs, and when the temp cleanup last ran.
///
/// Every one of them is off or on its own: a weekly cleanup that empties the
/// temp folders, a RAM trim when the machine goes idle, and the existing trim
/// when Focus Mode starts.
class MaintenanceSettings extends Equatable {
  const MaintenanceSettings({
    this.tempCleanupEnabled = false,
    this.tempCleanupInterval = MaintenanceInterval.weekly,
    this.lastTempCleanupAt,
    this.purgeRamOnIdleEnabled = false,
    this.purgeRamOnFocusModeStart = true,
  });

  /// Empties the user and Windows temp folders on the interval below. Nothing
  /// else is ever touched by the automatic run.
  final bool tempCleanupEnabled;

  /// How often that run happens: a number and a unit, weekly by default.
  final MaintenanceInterval tempCleanupInterval;

  /// When the weekly cleanup last finished. Null until it has run once.
  final DateTime? lastTempCleanupAt;

  /// Trims every process's working set once the machine has been idle for a
  /// while, with a cooldown so it cannot loop.
  final bool purgeRamOnIdleEnabled;

  /// The Focus Mode trim that already existed, surfaced here as well.
  final bool purgeRamOnFocusModeStart;

  MaintenanceSettings copyWith({
    bool? tempCleanupEnabled,
    MaintenanceInterval? tempCleanupInterval,
    DateTime? lastTempCleanupAt,
    bool clearLastTempCleanup = false,
    bool? purgeRamOnIdleEnabled,
    bool? purgeRamOnFocusModeStart,
  }) {
    return MaintenanceSettings(
      tempCleanupEnabled: tempCleanupEnabled ?? this.tempCleanupEnabled,
      tempCleanupInterval: tempCleanupInterval ?? this.tempCleanupInterval,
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
        tempCleanupEnabled,
        tempCleanupInterval,
        lastTempCleanupAt,
        purgeRamOnIdleEnabled,
        purgeRamOnFocusModeStart,
      ];
}
