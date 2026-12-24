import '../entities/advanced_settings.dart';
import '../entities/data_settings.dart';
import '../entities/notification_settings.dart';
import '../entities/settings_snapshot.dart';
import 'settings_document_values.dart';
import 'settings_limits.dart';

NotificationSettings notificationsFromDocument(
  Map<String, Object?> group,
  SettingsSnapshot current,
) {
  final NotificationSettings base = current.notifications;
  return base.copyWith(
    alertOnHeavyApp:
        documentBool(group, 'alertOnHeavyApp', base.alertOnHeavyApp),
    dailySummary: documentBool(group, 'dailySummary', base.dailySummary),
    quietHoursEnabled:
        documentBool(group, 'quietHoursEnabled', base.quietHoursEnabled),
    quietHoursStartMinutes: SettingsLimits.quietMinute(
      documentInt(group, 'quietHoursStartMinutes', base.quietHoursStartMinutes),
    ),
    quietHoursEndMinutes: SettingsLimits.quietMinute(
      documentInt(group, 'quietHoursEndMinutes', base.quietHoursEndMinutes),
    ),
  );
}

DataSettings dataFromDocument(
  Map<String, Object?> group,
  SettingsSnapshot current,
) {
  return current.data.copyWith(
    logRetentionDays: SettingsLimits.retention(
      documentInt(group, 'logRetentionDays', current.data.logRetentionDays),
    ),
  );
}

AdvancedSettings advancedFromDocument(
  Map<String, Object?> group,
  SettingsSnapshot current,
) {
  return current.advanced.copyWith(
    diagnosticsEnabled: documentBool(
      group,
      'diagnosticsEnabled',
      current.advanced.diagnosticsEnabled,
    ),
  );
}
