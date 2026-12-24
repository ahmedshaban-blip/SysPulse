import 'package:shared_preferences/shared_preferences.dart';

import '../domain/entities/settings_snapshot.dart';
import '../domain/repositories/settings_store.dart';
import 'settings_prefs_reader.dart';
import 'settings_prefs_writer.dart';

/// The settings, on disk beside the app's other preferences.
class SharedPrefsSettingsStore implements SettingsStore {
  const SharedPrefsSettingsStore(this._prefs);

  final SharedPreferences _prefs;

  @override
  Future<SettingsSnapshot> load() async => readSettings(_prefs);

  @override
  Future<void> save(SettingsSnapshot snapshot) =>
      writeSettings(_prefs, snapshot);
}
