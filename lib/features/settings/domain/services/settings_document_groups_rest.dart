import '../entities/advanced_settings.dart';
import '../entities/data_settings.dart';
import '../entities/maintenance_interval.dart';
import '../entities/maintenance_settings.dart';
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

MaintenanceSettings maintenanceFromDocument(
  Map<String, Object?> group,
  SettingsSnapshot current,
) {
  final MaintenanceSettings base = current.maintenance;
  final DateTime? lastRun = documentDate(group['lastTempCleanupAt']);
  return MaintenanceSettings(
    tempCleanupEnabled: documentBool(
      group,
      'tempCleanupEnabled',
      base.tempCleanupEnabled,
    ),
    tempCleanupInterval: MaintenanceInterval.tryParse(
          group['tempCleanupInterval'] is String
              ? group['tempCleanupInterval']! as String
              : null,
        ) ??
        base.tempCleanupInterval,
    lastTempCleanupAt: lastRun ?? base.lastTempCleanupAt,
    purgeRamOnIdleEnabled: documentBool(
      group,
      'purgeRamOnIdleEnabled',
      base.purgeRamOnIdleEnabled,
    ),
    purgeRamOnFocusModeStart: documentBool(
      group,
      'purgeRamOnFocusModeStart',
      base.purgeRamOnFocusModeStart,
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
