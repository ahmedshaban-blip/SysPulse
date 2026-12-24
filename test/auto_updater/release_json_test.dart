import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/features/auto_updater/data/release_json.dart';
import 'package:syspulse/features/auto_updater/domain/entities/release_info.dart';

const String _setup =
    'https://github.com/ahmedshaban-blip/SysPulse/releases/download/'
    'v1.3.0/SysPulse-1.3.0-setup.exe';

Map<String, Object?> _asset(String name, [String? url]) => <String, Object?>{
      'name': name,
      'browser_download_url': url ?? 'https://example.invalid/$name',
    };

/// The shape GitHub's releases/latest returns, trimmed to what we read.
Map<String, Object?> _release({
  Object? tag = 'v1.3.0',
  Object? body = 'Fixes the tray popup after sleep.',
  Object? prerelease = false,
  List<Object?>? assets,
}) {
  return <String, Object?>{
    'tag_name': tag,
    'body': body,
    'prerelease': prerelease,
    'assets': assets ??
        <Object?>[
          _asset('SysPulse-1.3.0-setup.exe', _setup),
          _asset('source-code.zip'),
        ],
  };
}

String _json(Map<String, Object?> body) => jsonEncode(body);

void main() {
  test('reads the tag, the notes and the installer URL', () {
    final ReleaseInfo? release = parseLatestRelease(_json(_release()));

    expect(release, isNotNull);
    expect(release!.tag, 'v1.3.0');
    expect(release.version.toString(), '1.3.0');
    expect(release.notes, 'Fixes the tray popup after sleep.');
    expect(release.downloadUrl, _setup);
    expect(release.isPrerelease, isFalse);
  });

  test('prefers the -setup.exe asset over every other asset', () {
    final ReleaseInfo? release = parseLatestRelease(
      _json(
        _release(
          assets: <Object?>[
            _asset('source-code.zip'),
            _asset('SysPulse-1.3.0-setup.exe', _setup),
          ],
        ),
      ),
    );

    expect(release!.downloadUrl, _setup);
  });

  test('falls back to the only .exe, then to the first asset', () {
    final ReleaseInfo? portable = parseLatestRelease(
      _json(
        _release(
          assets: <Object?>[
            _asset('notes.txt'),
            _asset('SysPulse-1.3.0-portable.exe'),
          ],
        ),
      ),
    );
    expect(
      portable!.downloadUrl,
      'https://example.invalid/SysPulse-1.3.0-portable.exe',
    );

    final ReleaseInfo? firstOnly = parseLatestRelease(
      _json(_release(assets: <Object?>[_asset('notes.txt')])),
    );
    expect(firstOnly!.downloadUrl, 'https://example.invalid/notes.txt');
  });

  test('a release with no assets still parses, with no download URL', () {
    final ReleaseInfo? release =
        parseLatestRelease(_json(_release(assets: <Object?>[])));

    expect(release, isNotNull);
    expect(release!.downloadUrl, isNull);
  });

  test('a missing body reads as empty notes, not as a failure', () {
    final ReleaseInfo? release =
        parseLatestRelease(_json(_release(body: null)));

    expect(release, isNotNull);
    expect(release!.notes, '');
  });

  test('the prerelease flag is carried through', () {
    final ReleaseInfo? release =
        parseLatestRelease(_json(_release(prerelease: true)));

    expect(release!.isPrerelease, isTrue);
  });

  test('an unparsable tag keeps the release but leaves version null', () {
    final ReleaseInfo? release =
        parseLatestRelease(_json(_release(tag: 'nightly')));

    expect(release, isNotNull);
    expect(release!.version, isNull);
    expect(release.tag, 'nightly');
  });

  test('no tag at all is not a release', () {
    expect(parseLatestRelease(_json(_release(tag: null))), isNull);
    expect(parseLatestRelease(_json(_release(tag: ''))), isNull);
  });

  test('malformed bodies return null instead of throwing', () {
    const List<String> broken = <String>[
      '',
      'not json',
      '{"tag_name": "v1.3.0",',
      '[]',
      '"v1.3.0"',
      'null',
    ];
    for (final String body in broken) {
      expect(parseLatestRelease(body), isNull, reason: 'body: $body');
    }
  });
}
