import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/features/auto_updater/domain/entities/app_version.dart';

AppVersion _v(String raw) {
  final AppVersion? parsed = AppVersion.tryParse(raw);
  expect(parsed, isNotNull, reason: '"$raw" should parse');
  return parsed!;
}

void main() {
  group('parsing', () {
    test('accepts a plain version and a v-prefixed tag', () {
      expect(_v('1.2.0'), const AppVersion(major: 1, minor: 2, patch: 0));
      expect(_v('v1.2.0'), _v('1.2.0'));
      expect(_v('V1.2.0'), _v('1.2.0'));
      expect(_v('  v1.2.0  '), _v('1.2.0'));
    });

    test('reads the build number after a plus', () {
      final AppVersion version = _v('1.2.0+6');
      expect(version.major, 1);
      expect(version.build, 6);
    });

    test('pads a short tag with zeros', () {
      expect(_v('v1.3'), _v('1.3.0'));
      expect(_v('v2'), _v('2.0.0'));
    });

    test('marks a hyphen suffix as a prerelease', () {
      final AppVersion beta = _v('v1.3.0-beta.1');
      expect(beta.isPrerelease, isTrue);
      expect(beta.isNewerThan(_v('1.2.0')), isTrue);
      expect(_v('1.3.0').isPrerelease, isFalse);
    });

    test('refuses junk instead of guessing', () {
      const List<String> junk = <String>[
        '',
        '   ',
        'v',
        'latest',
        '1.x.0',
        '1.2.0.3',
        'release-1.2.3',
        '1.2.0+beta',
      ];
      for (final String raw in junk) {
        expect(
          AppVersion.tryParse(raw),
          isNull,
          reason: '"$raw" is not a version and must not be read as one',
        );
      }
    });
  });

  group('comparison', () {
    test('1.10.0 is newer than 1.9.9', () {
      expect(_v('1.10.0').isNewerThan(_v('1.9.9')), isTrue);
      expect(_v('1.9.9').isNewerThan(_v('1.10.0')), isFalse);
    });

    test('a higher major wins over a higher minor', () {
      expect(_v('v2.0.0').isNewerThan(_v('1.99.99')), isTrue);
      expect(_v('1.99.99').isNewerThan(_v('2.0.0')), isFalse);
    });

    test('the same version compares equal across the v prefix', () {
      expect(_v('v1.2.0').compareTo(_v('1.2.0')), 0);
      expect(_v('v1.2.0').isNewerThan(_v('1.2.0')), isFalse);
    });

    test('a build number breaks a tie', () {
      expect(_v('1.2.0+7').isNewerThan(_v('1.2.0+6')), isTrue);
      expect(_v('1.2.0+6').isNewerThan(_v('1.2.0+7')), isFalse);
      expect(_v('1.2.0+6').isNewerThan(_v('1.2.0')), isTrue);
    });

    test('the running 1.2.0+6 build is not older than the v1.2.0 tag', () {
      // The tag carries no build number; that must never look like an update.
      expect(_v('v1.2.0').isNewerThan(_v('1.2.0+6')), isFalse);
    });

    test('a prerelease sorts below its release', () {
      expect(_v('1.3.0-beta.1').isNewerThan(_v('1.3.0')), isFalse);
      expect(_v('1.3.0').isNewerThan(_v('1.3.0-beta.1')), isTrue);
    });
  });
}
