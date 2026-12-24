/// The few facts the updater remembers between launches.
abstract class UpdatePreferencesStore {
  Future<DateTime?> lastCheckAt();

  Future<void> saveLastCheckAt(DateTime at);

  Future<DateTime?> snoozeUntil();

  Future<void> saveSnoozeUntil(DateTime at);

  /// Versions the user pressed "Skip this version" for.
  Future<Set<String>> skippedVersions();

  Future<void> skipVersion(String version);
}
