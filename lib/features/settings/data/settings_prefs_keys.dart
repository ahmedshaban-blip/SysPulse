import 'package:shared_preferences/shared_preferences.dart';

/// Every key the settings screen writes, in one place so a rename cannot leave
/// half the app reading an old one.
class SettingsPrefsKeys {
  const SettingsPrefsKeys._();

  /// Shared with OverlayCubit, which reads it at launch. Do not rename.
  static const String darkMode = 'syspulse_dark_mode';

  static const String language = 'syspulse_settings_language_v1';
  static const String startMinimized = 'syspulse_settings_start_minimized_v1';
  static const String singleInstance = 'syspulse_settings_single_instance_v1';
  static const String checkForUpdates = 'syspulse_settings_check_updates_v1';
  static const String refreshSeconds = 'syspulse_settings_refresh_seconds_v1';
  static const String widgetMetric = 'syspulse_settings_widget_metric_v1';
  static const String widgetLayerMode =
      'syspulse_settings_widget_layer_mode_v1';
  static const String networkMetricMode =
      'syspulse_settings_network_metric_v1';
  static const String showCompactNetworkSpeed =
      'syspulse_settings_network_speed_compact_v1';
  static const String showExpandedNetworkSpeed =
      'syspulse_settings_network_speed_expanded_v1';
  static const String heavyCpu = 'syspulse_settings_heavy_cpu_v1';
  static const String heavyMemory = 'syspulse_settings_heavy_memory_v1';
  static const String confirmKill = 'syspulse_settings_confirm_kill_v1';
  static const String confirmFreeze = 'syspulse_settings_confirm_freeze_v1';
  static const String restorePoint = 'syspulse_settings_restore_point_v1';
  static const String protectedProcesses =
      'syspulse_settings_protected_processes_v1';
  static const String exceptions = 'syspulse_settings_exceptions_v1';
  static const String alertOnHeavyApp = 'syspulse_settings_alert_heavy_app_v1';
  static const String dailySummary = 'syspulse_settings_daily_summary_v1';
  static const String quietHoursEnabled =
      'syspulse_settings_quiet_hours_enabled_v1';
  static const String quietStart = 'syspulse_settings_quiet_start_v1';
  static const String quietEnd = 'syspulse_settings_quiet_end_v1';
  static const String logRetention = 'syspulse_settings_log_retention_v1';
  static const String diagnostics = 'syspulse_settings_diagnostics_v1';

  /// The interval and its switch. The old weekly switch is kept beside them so
  /// an install that predates intervals keeps the choice it made.
  static const String tempCleanupEnabled =
      'syspulse_settings_temp_cleanup_enabled_v1';
  static const String tempCleanupInterval =
      'syspulse_settings_temp_cleanup_interval_v1';
  static const String weeklyTempCleanup =
      'syspulse_settings_weekly_temp_cleanup_v1';
  static const String lastTempCleanup = 'syspulse_settings_last_temp_cleanup_v1';
  static const String purgeRamOnIdle = 'syspulse_settings_purge_ram_idle_v1';

  /// Shared with FocusModeCubit, which reads it at launch. Do not rename.
  static const String focusPurgeRam = 'syspulse_focus_purge_ram_v1';
}

/// Typed reads that never throw: a value stored as the wrong type reads as the
/// default instead of crashing the screen.
class SettingsPrefsReader {
  const SettingsPrefsReader(this._prefs);

  final SharedPreferences _prefs;

  bool boolValue(String key, bool fallback) {
    final Object? raw = _prefs.get(key);
    return raw is bool ? raw : fallback;
  }

  int intValue(String key, int fallback) {
    final Object? raw = _prefs.get(key);
    return raw is int ? raw : fallback;
  }

  String? textValue(String key) {
    final Object? raw = _prefs.get(key);
    return raw is String ? raw : null;
  }

  List<String> listValue(String key) {
    final Object? raw = _prefs.get(key);
    if (raw is List<String>) return raw;
    if (raw is List<Object?>) {
      return raw.whereType<String>().toList(growable: false);
    }
    return const <String>[];
  }
}
