import '../entities/general_settings.dart';
import '../entities/monitoring_settings.dart';
import '../entities/safety_settings.dart';
import '../entities/settings_snapshot.dart';
import 'settings_document_values.dart';
import 'settings_limits.dart';

GeneralSettings generalFromDocument(
  Map<String, Object?> group,
  SettingsSnapshot current,
) {
  final GeneralSettings base = current.general;
  return base.copyWith(
    launchWithWindows:
        documentBool(group, 'launchWithWindows', base.launchWithWindows),
    startMinimized: documentBool(group, 'startMinimized', base.startMinimized),
    singleInstance: documentBool(group, 'singleInstance', base.singleInstance),
    checkForUpdates:
        documentBool(group, 'checkForUpdates', base.checkForUpdates),
    language: documentLanguage(group['language'], base.language),
    themeMode: documentThemeMode(group['themeMode'], base.themeMode),
  );
}

MonitoringSettings monitoringFromDocument(
  Map<String, Object?> group,
  SettingsSnapshot current,
) {
  final MonitoringSettings base = current.monitoring;
  return base.copyWith(
    refreshSeconds: SettingsLimits.refresh(
      documentInt(group, 'refreshSeconds', base.refreshSeconds),
    ),
    widgetMetric: documentMetric(group['widgetMetric'], base.widgetMetric),
    widgetLayerMode:
        documentLayerMode(group['widgetLayerMode'], base.widgetLayerMode),
    networkMetricMode:
        documentNetworkMetric(group['networkMetricMode'], base.networkMetricMode),
    showCompactNetworkSpeed: documentBool(
      group,
      'showCompactNetworkSpeed',
      base.showCompactNetworkSpeed,
    ),
    showExpandedNetworkSpeed: documentBool(
      group,
      'showExpandedNetworkSpeed',
      base.showExpandedNetworkSpeed,
    ),
    heavyCpuPercent: SettingsLimits.cpu(
      documentInt(group, 'heavyCpuPercent', base.heavyCpuPercent),
    ),
    heavyMemoryMb: SettingsLimits.memory(
      documentInt(group, 'heavyMemoryMb', base.heavyMemoryMb),
    ),
  );
}

SafetySettings safetyFromDocument(
  Map<String, Object?> group,
  SettingsSnapshot current,
) {
  final SafetySettings base = current.safety;
  return base.copyWith(
    confirmBeforeKill:
        documentBool(group, 'confirmBeforeKill', base.confirmBeforeKill),
    confirmBeforeFreeze:
        documentBool(group, 'confirmBeforeFreeze', base.confirmBeforeFreeze),
    restorePointBeforeCleaning: documentBool(
      group,
      'restorePointBeforeCleaning',
      base.restorePointBeforeCleaning,
    ),
    protectedProcesses: documentExecutables(
      group['protectedProcesses'],
      base.protectedProcesses,
    ),
    exceptions: documentExecutables(group['exceptions'], base.exceptions),
  );
}
