import 'dart:convert';

import '../entities/settings_snapshot.dart';
import 'settings_document_groups.dart';
import 'settings_document_groups_rest.dart';

/// Reads a settings document over [current]: named values change, omitted ones
/// keep what the app already had, unknown groups and keys are ignored, and every
/// number is clamped like any other input.
///
/// Returns null when the text names no group this app knows, so a stray file
/// cannot quietly wipe the settings.
SettingsSnapshot? decodeSettings(String raw, SettingsSnapshot current) {
  final Object? decoded;
  try {
    decoded = jsonDecode(raw);
  } on FormatException {
    return null;
  }
  if (decoded is! Map<String, Object?>) return null;
  final Map<String, Object?> document = decoded;

  bool recognised = false;
  Map<String, Object?>? group(String name) {
    final Object? value = document[name];
    if (value is! Map<String, Object?>) return null;
    recognised = true;
    return value;
  }

  final Map<String, Object?>? general = group('general');
  final Map<String, Object?>? monitoring = group('monitoring');
  final Map<String, Object?>? safety = group('safety');
  final Map<String, Object?>? notifications = group('notifications');
  final Map<String, Object?>? data = group('data');
  final Map<String, Object?>? advanced = group('advanced');
  final Map<String, Object?>? maintenance = group('maintenance');
  if (!recognised) return null;

  return SettingsSnapshot(
    general: general == null
        ? current.general
        : generalFromDocument(general, current),
    monitoring: monitoring == null
        ? current.monitoring
        : monitoringFromDocument(monitoring, current),
    safety:
        safety == null ? current.safety : safetyFromDocument(safety, current),
    notifications: notifications == null
        ? current.notifications
        : notificationsFromDocument(notifications, current),
    data: data == null ? current.data : dataFromDocument(data, current),
    advanced: advanced == null
        ? current.advanced
        : advancedFromDocument(advanced, current),
    maintenance: maintenance == null
        ? current.maintenance
        : maintenanceFromDocument(maintenance, current),
  );
}
