import 'package:equatable/equatable.dart';

class NotificationSettings extends Equatable {
  const NotificationSettings({
    this.alertOnHeavyApp = false,
    this.dailySummary = false,
    this.quietHoursEnabled = false,
    this.quietHoursStartMinutes = 22 * 60,
    this.quietHoursEndMinutes = 7 * 60,
  });

  final bool alertOnHeavyApp;
  final bool dailySummary;
  final bool quietHoursEnabled;

  /// Minutes from midnight, so 22:00 is 1320 and 07:00 is 420.
  final int quietHoursStartMinutes;
  final int quietHoursEndMinutes;

  NotificationSettings copyWith({
    bool? alertOnHeavyApp,
    bool? dailySummary,
    bool? quietHoursEnabled,
    int? quietHoursStartMinutes,
    int? quietHoursEndMinutes,
  }) {
    return NotificationSettings(
      alertOnHeavyApp: alertOnHeavyApp ?? this.alertOnHeavyApp,
      dailySummary: dailySummary ?? this.dailySummary,
      quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
      quietHoursStartMinutes:
          quietHoursStartMinutes ?? this.quietHoursStartMinutes,
      quietHoursEndMinutes: quietHoursEndMinutes ?? this.quietHoursEndMinutes,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        alertOnHeavyApp,
        dailySummary,
        quietHoursEnabled,
        quietHoursStartMinutes,
        quietHoursEndMinutes,
      ];
}
