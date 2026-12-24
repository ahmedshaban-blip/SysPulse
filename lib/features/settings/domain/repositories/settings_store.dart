import '../entities/settings_snapshot.dart';

/// Where the settings live between launches.
///
/// [load] never throws and never writes: a fresh install gets the defaults, and
/// nothing reaches the disk until the user changes something.
abstract class SettingsStore {
  Future<SettingsSnapshot> load();

  Future<void> save(SettingsSnapshot snapshot);
}
