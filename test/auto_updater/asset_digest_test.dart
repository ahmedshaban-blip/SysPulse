import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/features/auto_updater/domain/services/asset_digest.dart';

const String _hex =
    'a3f5c1e9b7d24680f1e2d3c4b5a697887766554433221100ffeeddccbbaa9988';

void main() {
  group('a published digest is only trusted when it can be checked', () {
    test('sha256 is read, in any case', () {
      final ({String algorithm, String value})? parsed =
          AssetDigest.parse('sha256:${_hex.toUpperCase()}');
      expect(parsed?.algorithm, 'sha256');
      expect(parsed?.value, _hex);
    });

    test('anything else is refused rather than guessed at', () {
      expect(AssetDigest.parse(null), isNull);
      expect(AssetDigest.parse(''), isNull);
      expect(AssetDigest.parse('sha256:'), isNull);
      expect(AssetDigest.parse('md5:abc123'), isNull);
      expect(AssetDigest.parse(_hex), isNull);
      expect(AssetDigest.parse('sha256:not-hex'), isNull);
    });

    test('the file matches only when the digests are equal', () {
      expect(AssetDigest.matches('sha256:$_hex', _hex), isTrue);
      expect(AssetDigest.matches('sha256:$_hex', _hex.toUpperCase()), isTrue);
      expect(AssetDigest.matches('sha256:$_hex', 'b' * 64), isFalse);
    });

    test('no digest, or no computed one, never counts as a match', () {
      expect(AssetDigest.matches(null, _hex), isFalse);
      expect(AssetDigest.matches('sha256:$_hex', null), isFalse);
      expect(AssetDigest.matches('md5:$_hex', _hex), isFalse);
    });
  });
}
