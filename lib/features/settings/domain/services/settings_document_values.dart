import 'package:flutter/material.dart';

import '../entities/app_language.dart';
import '../entities/network_metric_mode.dart';
import '../entities/widget_layer_mode.dart';
import '../entities/widget_metric.dart';
import 'settings_limits.dart';

/// Typed reads for one settings document. A value of the wrong type is treated
/// as if the key were missing, so a hand-edited file cannot crash the import.

bool documentBool(Map<String, Object?> map, String key, bool fallback) {
  final Object? value = map[key];
  return value is bool ? value : fallback;
}

int documentInt(Map<String, Object?> map, String key, int fallback) {
  final Object? value = map[key];
  if (value is int) return value;
  if (value is double) return value.round();
  return fallback;
}

AppLanguage documentLanguage(Object? value, AppLanguage fallback) {
  if (value is! String) return fallback;
  final String code = value.trim().toLowerCase();
  for (final AppLanguage language in AppLanguage.values) {
    if (language.code == code) return language;
  }
  return fallback;
}

WidgetMetric documentMetric(Object? value, WidgetMetric fallback) {
  if (value is! String) return fallback;
  for (final WidgetMetric metric in WidgetMetric.values) {
    if (metric.name == value) return metric;
  }
  return fallback;
}

NetworkMetricMode documentNetworkMetric(
  Object? value,
  NetworkMetricMode fallback,
) {
  if (value is! String) return fallback;
  for (final NetworkMetricMode mode in NetworkMetricMode.values) {
    if (mode.name == value) return mode;
  }
  return fallback;
}

WidgetLayerMode documentLayerMode(Object? value, WidgetLayerMode fallback) {
  if (value is! String) return fallback;
  for (final WidgetLayerMode mode in WidgetLayerMode.values) {
    if (mode.name == value) return mode;
  }
  return fallback;
}

ThemeMode documentThemeMode(Object? value, ThemeMode fallback) {
  switch (value) {
    case 'light':
      return ThemeMode.light;
    case 'dark':
      return ThemeMode.dark;
    case 'system':
      return ThemeMode.system;
    default:
      return fallback;
  }
}

/// An ISO 8601 timestamp, or null. A value that does not parse reads as if the
/// key were missing.
DateTime? documentDate(Object? value) {
  if (value is! String) return null;
  return DateTime.tryParse(value);
}

/// Process names are stored the way Windows spells them, deduplicated, in the
/// order the file listed them.
List<String> documentExecutables(Object? value, List<String> fallback) {
  if (value is! List<Object?>) return fallback;
  final List<String> names = <String>[];
  for (final Object? entry in value) {
    if (entry is! String) continue;
    final String normalized = SettingsLimits.executableName(entry);
    if (normalized.isNotEmpty && !names.contains(normalized)) {
      names.add(normalized);
    }
  }
  return names;
}
