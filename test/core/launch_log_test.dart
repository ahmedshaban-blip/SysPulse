import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:syspulse/core/diagnostics/launch_log.dart';

/// The launch log is what a start that dies before its window leaves behind, so
/// it has to write, and it has to never be the reason a start dies.
void main() {
  late Directory directory;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('syspulse_launch_log');
  });

  tearDown(() {
    if (directory.existsSync()) directory.deleteSync(recursive: true);
  });

  File logFile() => File(p.join(directory.path, LaunchLog.fileName));

  test('writes one line per stage, in the order they happened', () async {
    final LaunchLog log = LaunchLog(logFile());
    await log.note('launch', '--startup');
    await log.note('settings');

    final List<String> lines = logFile().readAsLinesSync();
    expect(lines, hasLength(2));
    expect(lines.first, contains('| launch | --startup'));
    expect(lines.last, contains('| settings'));
    expect(lines.last, isNot(contains('--startup')));
  });

  test('an error is written with its reason and stack', () async {
    final LaunchLog log = LaunchLog(logFile());
    await log.failure('tray icon attempt 1', StateError('no shell'));

    final String text = logFile().readAsStringSync();
    expect(text, contains('| tray icon attempt 1 | ERROR Bad state: no shell'));
  });

  test('a silent log has no file and writes nothing', () async {
    const LaunchLog log = LaunchLog.silent();
    await log.note('launch', 'quiet');
    expect(log.file, isNull);
    expect(directory.listSync(), isEmpty);
  });

  test('a folder that is not there does not throw', () async {
    final LaunchLog log = LaunchLog(File(p.join(directory.path, 'gone', 'launch.log')));
    await expectLater(log.note('launch'), completes);
    await expectLater(log.failure('launch', 'boom'), completes);
  });

  test('the oldest lines are dropped once the file is too big', () async {
    final File file = logFile();
    file.writeAsStringSync('x' * (LaunchLog.maxBytes + 10));

    await LaunchLog(file).note('launch');

    final String text = file.readAsStringSync();
    expect(text, contains('(earlier launches trimmed)'));
    expect(text, contains('| launch'));
    expect(text.length, lessThan(LaunchLog.maxBytes));
  });
}
