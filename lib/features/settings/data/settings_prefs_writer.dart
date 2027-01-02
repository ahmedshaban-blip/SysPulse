import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/entities/settings_snapshot.dart';
import 'settings_prefs_keys.dart';

/// Writes the whole snapshot. `launchWithWindows` is left out on purpose: the
/// Run entry is the truth, and a second copy here could only disagree with it.
Future<void> writeSettings(
  SharedPreferences prefs,
  SettingsSnapshot snapshot,
) async {
  await prefs.setString(
    SettingsPrefsKeys.language,
    snapshot.general.language.code,
  );
  await prefs.setBool(
    SettingsPrefsKeys.darkMode,
    snapshot.general.themeMode != ThemeMode.light,
  );
  await prefs.setBool(
    SettingsPrefsKeys.startMinimized,
    snapshot.general.startMinimized,
  );
  await prefs.setBool(
    SettingsPrefsKeys.singleInstance,
    snapshot.general.singleInstance,
  );
  await prefs.setBool(
    SettingsPrefsKeys.checkForUpdates,
    snapshot.general.checkForUpdates,
  );

  await prefs.setInt(
    SettingsPrefsKeys.refreshSeconds,
    snapshot.monitoring.refreshSeconds,
  );
  await prefs.setString(
    SettingsPrefsKeys.widgetMetric,
    snapshot.monitoring.widgetMetric.name,
  );
  await prefs.setString(
    SettingsPrefsKeys.widgetLayerMode,
    snapshot.monitoring.widgetLayerMode.name,
  );
  await prefs.setString(
    SettingsPrefsKeys.networkMetricMode,
    snapshot.monitoring.networkMetricMode.name,
  );
  await prefs.setBool(
    SettingsPrefsKeys.showCompactNetworkSpeed,
    snapshot.monitoring.showCompactNetworkSpeed,
  );
  await prefs.setBool(
    SettingsPrefsKeys.showExpandedNetworkSpeed,
    snapshot.monitoring.showExpandedNetworkSpeed,
  );
  await prefs.setInt(
    SettingsPrefsKeys.heavyCpu,
    snapshot.monitoring.heavyCpuPercent,
  );
  await prefs.setInt(
    SettingsPrefsKeys.heavyMemory,
    snapshot.monitoring.heavyMemoryMb,
  );

  await prefs.setBool(
    SettingsPrefsKeys.confirmKill,
    snapshot.safety.confirmBeforeKill,
  );
  await prefs.setBool(
    SettingsPrefsKeys.confirmFreeze,
    snapshot.safety.confirmBeforeFreeze,
  );
  await prefs.setBool(
    SettingsPrefsKeys.restorePoint,
    snapshot.safety.restorePointBeforeCleaning,
  );
  await prefs.setStringList(
    SettingsPrefsKeys.protectedProcesses,
    snapshot.safety.protectedProcesses,
  );
  await prefs.setStringList(
    SettingsPrefsKeys.exceptions,
    snapshot.safety.exceptions,
  );

  await prefs.setBool(
    SettingsPrefsKeys.alertOnHeavyApp,
    snapshot.notifications.alertOnHeavyApp,
  );
  await prefs.setBool(
    SettingsPrefsKeys.dailySummary,
    snapshot.notifications.dailySummary,
  );
  await prefs.setBool(
    SettingsPrefsKeys.quietHoursEnabled,
    snapshot.notifications.quietHoursEnabled,
  );
  await prefs.setInt(
    SettingsPrefsKeys.quietStart,
    snapshot.notifications.quietHoursStartMinutes,
  );
  await prefs.setInt(
    SettingsPrefsKeys.quietEnd,
    snapshot.notifications.quietHoursEndMinutes,
  );

  await prefs.setInt(
    SettingsPrefsKeys.logRetention,
    snapshot.data.logRetentionDays,
  );
  await prefs.setBool(
    SettingsPrefsKeys.diagnostics,
    snapshot.advanced.diagnosticsEnabled,
  );

  await prefs.setBool(
    SettingsPrefsKeys.tempCleanupEnabled,
    snapshot.maintenance.tempCleanupEnabled,
  );
  await prefs.setString(
    SettingsPrefsKeys.tempCleanupInterval,
    snapshot.maintenance.tempCleanupInterval.storageValue,
  );
  final DateTime? lastCleanup = snapshot.maintenance.lastTempCleanupAt;
  if (lastCleanup == null) {
    await prefs.remove(SettingsPrefsKeys.lastTempCleanup);
  } else {
    await prefs.setString(
      SettingsPrefsKeys.lastTempCleanup,
      lastCleanup.toIso8601String(),
    );
  }
  await prefs.setBool(
    SettingsPrefsKeys.purgeRamOnIdle,
    snapshot.maintenance.purgeRamOnIdleEnabled,
  );
  await prefs.setBool(
    SettingsPrefsKeys.focusPurgeRam,
    snapshot.maintenance.purgeRamOnFocusModeStart,
  );
}
