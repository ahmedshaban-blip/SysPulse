part of 'settings_cubit.dart';

/// The Notifications section: the heavy-app alert, the daily summary and the
/// quiet window, whose two ends are held inside one day.
extension SettingsCubitNotifications on SettingsCubit {
  Future<void> setAlertOnHeavyApp(bool value) => _apply(
        state.snapshot.copyWith(
          notifications: state.notifications.copyWith(alertOnHeavyApp: value),
        ),
      );

  Future<void> setDailySummary(bool value) => _apply(
        state.snapshot.copyWith(
          notifications: state.notifications.copyWith(dailySummary: value),
        ),
        message: value
            ? 'A daily summary will be waiting each morning.'
            : 'The daily summary is off.',
      );

  Future<void> setQuietHours({
    required bool enabled,
    required int startMinutes,
    required int endMinutes,
  }) =>
      _apply(
        state.snapshot.copyWith(
          notifications: state.notifications.copyWith(
            quietHoursEnabled: enabled,
            quietHoursStartMinutes:
                SettingsLimits.quietMinute(startMinutes),
            quietHoursEndMinutes: SettingsLimits.quietMinute(endMinutes),
          ),
        ),
      );
}
