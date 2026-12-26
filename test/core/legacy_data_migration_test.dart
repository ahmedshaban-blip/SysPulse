import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:syspulse/core/diagnostics/legacy_data_migration.dart';

/// The app used to write under the template identity `com.example`. These tests
/// pin the move: the old files arrive in the new folder, and nothing that is
/// already there is ever overwritten.
void main() {
  late Directory roaming;

  setUp(() {
    roaming = Directory.systemTemp.createTempSync('syspulse-migration');
  });

  tearDown(() {
    if (roaming.existsSync()) roaming.deleteSync(recursive: true);
  });

  Directory legacyDir() => Directory(
        p.join(roaming.path, LegacyDataMigration.legacyCompany,
            LegacyDataMigration.legacyProduct),
      );

  Directory currentDir() => Directory(
        p.join(roaming.path, LegacyDataMigration.company,
            LegacyDataMigration.product),
      );

  test('copies the old folder into the named one', () async {
    legacyDir().createSync(recursive: true);
    File(p.join(legacyDir().path, 'shared_preferences.json'))
        .writeAsStringSync('{"syspulse_dark_mode":true}');
    Directory(p.join(legacyDir().path, 'logs')).createSync(recursive: true);
    File(p.join(legacyDir().path, 'logs', 'launch.log'))
        .writeAsStringSync('perf | own cpu 1.0%');

    final int copied = await LegacyDataMigration.run(roaming: roaming);

    expect(copied, 2);
    expect(
      File(p.join(currentDir().path, 'shared_preferences.json')).existsSync(),
      isTrue,
    );
    expect(
      File(p.join(currentDir().path, 'logs', 'launch.log')).readAsStringSync(),
      'perf | own cpu 1.0%',
    );
    // The old folder is left alone: a copy can be repeated, a move cannot.
    expect(legacyDir().existsSync(), isTrue);
  });

  test('never overwrites what the app has already written', () async {
    legacyDir().createSync(recursive: true);
    File(p.join(legacyDir().path, 'shared_preferences.json'))
        .writeAsStringSync('{"old":true}');
    currentDir().createSync(recursive: true);
    File(p.join(currentDir().path, 'shared_preferences.json'))
        .writeAsStringSync('{"new":true}');

    final int copied = await LegacyDataMigration.run(roaming: roaming);

    expect(copied, 0);
    expect(
      File(p.join(currentDir().path, 'shared_preferences.json'))
          .readAsStringSync(),
      '{"new":true}',
    );
  });

  test('does nothing when there is no old folder', () async {
    expect(await LegacyDataMigration.run(roaming: roaming), 0);
    expect(currentDir().existsSync(), isFalse);
  });
}
