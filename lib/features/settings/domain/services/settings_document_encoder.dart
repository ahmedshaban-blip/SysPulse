import 'dart:convert';

import 'package:flutter/material.dart';

import '../entities/settings_snapshot.dart';

/// The settings as a portable document: six group keys, one camelCase field per
/// value, nothing else. Written to be read by a person as easily as by the app.
String encodeSettings(SettingsSnapshot snapshot) {
  final Map<String, Object?> document = <String, Object?>{
    'general': <String, Object?>{
      'launchWithWindows': snapshot.general.launchWithWindows,
      'startMinimized': snapshot.general.startMinimized,
      'singleInstance': snapshot.general.singleInstance,
      'checkForUpdates': snapshot.general.checkForUpdates,
      'language': snapshot.general.language.code,
      'themeMode': _themeName(snapshot.general.themeMode),
    },
    'monitoring': <String, Object?>{
      'refreshSeconds': snapshot.monitoring.refreshSeconds,
      'widgetMetric': snapshot.monitoring.widgetMetric.name,
      'widgetLayerMode': snapshot.monitoring.widgetLayerMode.name,
      'networkMetricMode': snapshot.monitoring.networkMetricMode.name,
      'showCompactNetworkSpeed':
          snapshot.monitoring.showCompactNetworkSpeed,
      'showExpandedNetworkSpeed':
          snapshot.monitoring.showExpandedNetworkSpeed,
      'heavyCpuPercent': snapshot.monitoring.heavyCpuPercent,
      'heavyMemoryMb': snapshot.monitoring.heavyMemoryMb,
    },
    'safety': <String, Object?>{
      'confirmBeforeKill': snapshot.safety.confirmBeforeKill,
      'confirmBeforeFreeze': snapshot.safety.confirmBeforeFreeze,
      'restorePointBeforeCleaning': snapshot.safety.restorePointBeforeCleaning,
      'protectedProcesses': snapshot.safety.protectedProcesses,
      'exceptions': snapshot.safety.exceptions,
    },
    'notifications': <String, Object?>{
      'alertOnHeavyApp': snapshot.notifications.alertOnHeavyApp,
      'dailySummary': snapshot.notifications.dailySummary,
      'quietHoursEnabled': snapshot.notifications.quietHoursEnabled,
      'quietHoursStartMinutes': snapshot.notifications.quietHoursStartMinutes,
      'quietHoursEndMinutes': snapshot.notifications.quietHoursEndMinutes,
    },
    'data': <String, Object?>{
      'logRetentionDays': snapshot.data.logRetentionDays,
    },
    'advanced': <String, Object?>{
      'diagnosticsEnabled': snapshot.advanced.diagnosticsEnabled,
    },
    'maintenance': <String, Object?>{
      'tempCleanupEnabled': snapshot.maintenance.tempCleanupEnabled,
      'tempCleanupInterval':
          snapshot.maintenance.tempCleanupInterval.storageValue,
      'lastTempCleanupAt':
          snapshot.maintenance.lastTempCleanupAt?.toIso8601String(),
      'purgeRamOnIdleEnabled': snapshot.maintenance.purgeRamOnIdleEnabled,
      'purgeRamOnFocusModeStart':
          snapshot.maintenance.purgeRamOnFocusModeStart,
    },
  };
  return const JsonEncoder.withIndent('  ').convert(document);
}

String _themeName(ThemeMode mode) {
  switch (mode) {
    case ThemeMode.light:
      return 'light';
    case ThemeMode.system:
      return 'system';
    case ThemeMode.dark:
      return 'dark';
  }
}
