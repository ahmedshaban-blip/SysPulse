import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../domain/repositories/log_archive.dart';

/// The app's log folder on disk. Nothing here reads a log line; it only counts,
/// deletes and copies the files the app already writes.
class FileLogArchive implements LogArchive {
  const FileLogArchive({this.directoryOverride});

  /// Set by the container so the path shown in Settings is the path used here.
  final Directory? directoryOverride;

  static const String exportFileName = 'syspulse-log-export.txt';

  @override
  Future<void> clear() async {
    final Directory directory = await _directory();
    if (!directory.existsSync()) return;
    for (final FileSystemEntity entity in directory.listSync()) {
      if (entity is File) {
        try {
          entity.deleteSync();
        } on FileSystemException {
          // A log held open by the app is skipped, not fatal.
        }
      }
    }
  }

  @override
  Future<String> export() async {
    final Directory directory = await _directory();
    final File target = File(p.join(directory.path, exportFileName));
    final StringBuffer buffer = StringBuffer()
      ..writeln('SysPulse log export')
      ..writeln('Source: ${directory.path}')
      ..writeln('');
    if (directory.existsSync()) {
      for (final FileSystemEntity entity in directory.listSync()) {
        if (entity is! File) continue;
        buffer.writeln('== ${p.basename(entity.path)}');
        try {
          buffer.writeln(entity.readAsStringSync());
        } on FileSystemException {
          buffer.writeln('(could not be read)');
        }
      }
    }
    await directory.create(recursive: true);
    await target.writeAsString(buffer.toString());
    return target.path;
  }

  Future<Directory> _directory() async {
    final Directory? override = directoryOverride;
    if (override != null) return override;
    final Directory support = await getApplicationSupportDirectory();
    return Directory(p.join(support.path, 'logs'));
  }
}
