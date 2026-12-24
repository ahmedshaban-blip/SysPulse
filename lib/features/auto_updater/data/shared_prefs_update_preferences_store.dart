import 'package:shared_preferences/shared_preferences.dart';

import '../domain/repositories/update_preferences_store.dart';

/// The 24-hour gate, the snooze and the skip list, kept beside the app's other
/// settings so they survive a relaunch. Times are stored as ISO-8601 text.
class SharedPrefsUpdatePreferencesStore implements UpdatePreferencesStore {
  SharedPrefsUpdatePreferencesStore(this._prefs);

  final SharedPreferences _prefs;

  static const String lastCheckKey = 'syspulse_update_last_check_v1';
  static const String snoozeUntilKey = 'syspulse_update_snooze_until_v1';
  static const String skippedVersionsKey = 'syspulse_update_skipped_v1';

  @override
  Future<DateTime?> lastCheckAt() async => _readTime(lastCheckKey);

  @override
  Future<void> saveLastCheckAt(DateTime at) async {
    await _prefs.setString(lastCheckKey, at.toIso8601String());
  }

  @override
  Future<DateTime?> snoozeUntil() async => _readTime(snoozeUntilKey);

  @override
  Future<void> saveSnoozeUntil(DateTime at) async {
    await _prefs.setString(snoozeUntilKey, at.toIso8601String());
  }

  @override
  Future<Set<String>> skippedVersions() async {
    return (_prefs.getStringList(skippedVersionsKey) ?? const <String>[])
        .toSet();
  }

  @override
  Future<void> skipVersion(String version) async {
    final Set<String> skipped = await skippedVersions()
      ..add(version);
    final List<String> ordered = skipped.toList()..sort();
    await _prefs.setStringList(skippedVersionsKey, ordered);
  }

  /// A hand-edited or half-written value reads as "never", never as a crash.
  DateTime? _readTime(String key) {
    final String? raw = _prefs.getString(key);
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }
}
