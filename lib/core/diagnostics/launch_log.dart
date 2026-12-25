import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// The stage names the launch log uses, kept out of the files that write them
/// so no presentation file carries an English literal of its own.
class LaunchStage {
  const LaunchStage._();

  static const String trayIcon = 'tray icon';

  static String trayIconAttempt(int attempt) => 'tray icon attempt $attempt';

  static String trayIconReady(int attempt) => 'tray icon ready on attempt $attempt';
}

/// One line per launch, written before anything else can fail.
///
/// A launch that dies before its window exists leaves nothing to look at: no
/// window, no tray icon, no dialog. Every stage of the startup writes down what
/// it reached and the first error it hit, into the same folder Settings shows
/// and exports. Writing never throws, because a log that breaks the app it
/// describes is worse than no log.
class LaunchLog {
  const LaunchLog(this.file);

  /// Used where there is no log to write (tests, background isolates).
  const LaunchLog.silent() : file = null;

  static const String fileName = 'launch.log';

  /// Older lines are dropped once the file grows past this.
  static const int maxBytes = 512 * 1024;

  final File? file;

  Future<void> note(String stage, [String? detail]) => _write(stage, detail);

  Future<void> failure(String stage, Object error, [StackTrace? stack]) =>
      _write(stage, 'ERROR $error${stack == null ? '' : '\n$stack'}');

  Future<void> _write(String stage, String? detail) async {
    final File? target = file;
    if (target == null) return;
    final String suffix =
        detail == null || detail.isEmpty ? '' : ' | $detail';
    final String line =
        '${DateTime.now().toIso8601String()} | $stage$suffix';
    try {
      if (target.existsSync() && target.lengthSync() > maxBytes) {
        target.writeAsStringSync('(earlier launches trimmed)\n');
      }
      target.writeAsStringSync('$line\n', mode: FileMode.append, flush: true);
    } on FileSystemException {
      // The app has to start whether or not the disk cooperates.
    }
  }

  /// Opens the log in the folder Settings shows and exports from.
  static Future<LaunchLog> open() async {
    final Directory? directory = await _directory();
    if (directory == null) return const LaunchLog.silent();
    try {
      directory.createSync(recursive: true);
      return LaunchLog(File(p.join(directory.path, fileName)));
    } on FileSystemException {
      return const LaunchLog.silent();
    }
  }

  static Future<Directory?> _directory() async {
    try {
      final Directory support = await getApplicationSupportDirectory();
      return Directory(p.join(support.path, 'logs'));
    } on Object {
      final String? local = Platform.environment['LOCALAPPDATA'];
      if (local == null || local.isEmpty) return null;
      return Directory(p.join(local, 'SysPulse', 'logs'));
    }
  }
}
