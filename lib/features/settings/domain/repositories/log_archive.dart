/// The app's own log files: what "clear" and "export" act on.
abstract class LogArchive {
  Future<void> clear();

  /// Writes a copy and returns its full path, so the screen can show where the
  /// file went.
  Future<String> export();
}
