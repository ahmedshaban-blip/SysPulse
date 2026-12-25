/// A release asset's published digest, and whether a downloaded file is it.
///
/// GitHub publishes digests as `sha256:hex`. Anything else is ignored rather
/// than guessed at, because a digest this app cannot check must not be treated
/// as a match.
class AssetDigest {
  const AssetDigest._();

  static const String sha256 = 'sha256';

  /// The algorithm and value from `sha256:abc…`, or null when it is not a
  /// digest this app can check.
  static ({String algorithm, String value})? parse(String? digest) {
    if (digest == null) return null;
    final int colon = digest.indexOf(':');
    if (colon <= 0 || colon == digest.length - 1) return null;
    final String algorithm = digest.substring(0, colon).trim().toLowerCase();
    final String value = digest.substring(colon + 1).trim().toLowerCase();
    if (algorithm != sha256 || value.isEmpty) return null;
    if (!RegExp(r'^[0-9a-f]+$').hasMatch(value)) return null;
    return (algorithm: algorithm, value: value);
  }

  /// True only when the file's own digest is the published one.
  static bool matches(String? published, String? computed) {
    final ({String algorithm, String value})? expected = parse(published);
    if (expected == null || computed == null) return false;
    return expected.value == computed.trim().toLowerCase();
  }
}
