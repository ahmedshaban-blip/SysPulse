import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/entities/advanced_settings.dart';
import '../domain/entities/app_language.dart';
import '../domain/entities/data_settings.dart';
import '../domain/entities/general_settings.dart';
import '../domain/entities/maintenance_interval.dart';
import '../domain/entities/maintenance_settings.dart';
import '../domain/entities/network_metric_mode.dart';
import '../domain/entities/monitoring_settings.dart';
import '../domain/entities/notification_settings.dart';
import '../domain/entities/safety_settings.dart';
import '../domain/entities/settings_snapshot.dart';
import '../domain/entities/widget_layer_mode.dart';
import '../domain/entities/widget_metric.dart';
import '../domain/services/settings_limits.dart';
import 'settings_prefs_keys.dart';

/// Reads what is on disk over the defaults. Missing keys keep the default,
/// wrong-typed keys are ignored, and nothing is clamped on the way in so a
/// value stored by an older build is repaired by the next edit, not silently
/// rewritten at launch.
SettingsSnapshot readSettings(SharedPreferences prefs) {
  final SettingsPrefsReader r = SettingsPrefsReader(prefs);
  const SettingsSnapshot defaults = SettingsSnapshot();

  return SettingsSnapshot(
    general: GeneralSettings(
      startMinimized: r.boolValue(
        SettingsPrefsKeys.startMinimized,
        defaults.general.startMinimized,
      ),
      singleInstance: r.boolValue(
        SettingsPrefsKeys.singleInstance,
        defaults.general.singleInstance,
      ),
      checkForUpdates: r.boolValue(
        SettingsPrefsKeys.checkForUpdates,
        defaults.general.checkForUpdates,
      ),
      language: AppLanguage.fromCode(r.textValue(SettingsPrefsKeys.language)),
      themeMode: r.boolValue(SettingsPrefsKeys.darkMode, true)
          ? ThemeMode.dark
          : ThemeMode.light,
    ),
    monitoring: MonitoringSettings(
      refreshSeconds: SettingsLimits.refresh(
        r.intValue(
          SettingsPrefsKeys.refreshSeconds,
          defaults.monitoring.refreshSeconds,
        ),
      ),
      widgetMetric: WidgetMetric.fromName(
        r.textValue(SettingsPrefsKeys.widgetMetric),
      ),
      widgetLayerMode: WidgetLayerMode.fromName(
        r.textValue(SettingsPrefsKeys.widgetLayerMode),
      ),
      networkMetricMode: NetworkMetricMode.fromName(
        r.textValue(SettingsPrefsKeys.networkMetricMode),
      ),
      showCompactNetworkSpeed: r.boolValue(
        SettingsPrefsKeys.showCompactNetworkSpeed,
        defaults.monitoring.showCompactNetworkSpeed,
      ),
      showExpandedNetworkSpeed: r.boolValue(
        SettingsPrefsKeys.showExpandedNetworkSpeed,
        defaults.monitoring.showExpandedNetworkSpeed,
      ),
      heavyCpuPercent: SettingsLimits.cpu(
        r.intValue(
          SettingsPrefsKeys.heavyCpu,
          defaults.monitoring.heavyCpuPercent,
        ),
      ),
      heavyMemoryMb: SettingsLimits.memory(
        r.intValue(
          SettingsPrefsKeys.heavyMemory,
          defaults.monitoring.heavyMemoryMb,
        ),
      ),
    ),
    safety: SafetySettings(
      confirmBeforeKill: r.boolValue(
        SettingsPrefsKeys.confirmKill,
        defaults.safety.confirmBeforeKill,
      ),
      confirmBeforeFreeze: r.boolValue(
        SettingsPrefsKeys.confirmFreeze,
        defaults.safety.confirmBeforeFreeze,
      ),
      restorePointBeforeCleaning: r.boolValue(
        SettingsPrefsKeys.restorePoint,
        defaults.safety.restorePointBeforeCleaning,
      ),
      protectedProcesses: r.listValue(SettingsPrefsKeys.protectedProcesses),
      exceptions: r.listValue(SettingsPrefsKeys.exceptions),
    ),
    notifications: NotificationSettings(
      alertOnHeavyApp: r.boolValue(
        SettingsPrefsKeys.alertOnHeavyApp,
        defaults.notifications.alertOnHeavyApp,
      ),
      dailySummary: r.boolValue(
        SettingsPrefsKeys.dailySummary,
        defaults.notifications.dailySummary,
      ),
      quietHoursEnabled: r.boolValue(
        SettingsPrefsKeys.quietHoursEnabled,
        defaults.notifications.quietHoursEnabled,
      ),
      quietHoursStartMinutes: SettingsLimits.quietMinute(
        r.intValue(
          SettingsPrefsKeys.quietStart,
          defaults.notifications.quietHoursStartMinutes,
        ),
      ),
      quietHoursEndMinutes: SettingsLimits.quietMinute(
        r.intValue(
          SettingsPrefsKeys.quietEnd,
          defaults.notifications.quietHoursEndMinutes,
        ),
      ),
    ),
    data: DataSettings(
      logRetentionDays: SettingsLimits.retention(
        r.intValue(
          SettingsPrefsKeys.logRetention,
          defaults.data.logRetentionDays,
        ),
      ),
    ),
    maintenance: MaintenanceSettings(
      // An install from before intervals has only the weekly switch. Its
      // choice carries over as the switch, and the interval it was running -
      // one week - is what it keeps, so nothing about its behaviour changes
      // until the user picks something else.
      tempCleanupEnabled: r.boolValue(
        SettingsPrefsKeys.tempCleanupEnabled,
        r.boolValue(
          SettingsPrefsKeys.weeklyTempCleanup,
          defaults.maintenance.tempCleanupEnabled,
        ),
      ),
      tempCleanupInterval: MaintenanceInterval.tryParse(
            r.textValue(SettingsPrefsKeys.tempCleanupInterval),
          ) ??
          defaults.maintenance.tempCleanupInterval,
      lastTempCleanupAt:
          DateTime.tryParse(r.textValue(SettingsPrefsKeys.lastTempCleanup) ?? ''),
      purgeRamOnIdleEnabled: r.boolValue(
        SettingsPrefsKeys.purgeRamOnIdle,
        defaults.maintenance.purgeRamOnIdleEnabled,
      ),
      purgeRamOnFocusModeStart: r.boolValue(
        SettingsPrefsKeys.focusPurgeRam,
        defaults.maintenance.purgeRamOnFocusModeStart,
      ),
    ),
    advanced: AdvancedSettings(
      diagnosticsEnabled: r.boolValue(
        SettingsPrefsKeys.diagnostics,
        defaults.advanced.diagnosticsEnabled,
      ),
    ),
  );
}
