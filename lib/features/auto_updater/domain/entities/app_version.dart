import 'package:equatable/equatable.dart';

/// A release number the way tags and `pubspec.yaml` write it: `v1.2.0`,
/// `1.2.0+6`, `v1.3.0-beta.1`.
///
/// Parsing refuses anything it cannot read exactly. A tag nobody can parse is
/// not an update, so [tryParse] returns null rather than a guess.
class AppVersion extends Equatable implements Comparable<AppVersion> {
  const AppVersion({
    required this.major,
    required this.minor,
    required this.patch,
    this.build = 0,
    this.preRelease = '',
  });

  final int major;
  final int minor;
  final int patch;

  /// The `+N` build number. `0` when the tag carries none.
  final int build;

  /// The `-suffix` part, `''` on a final release.
  final String preRelease;

  bool get isPrerelease => preRelease.isNotEmpty;

  static final RegExp _pattern = RegExp(
    r'^[vV]?(\d+)(?:\.(\d+))?(?:\.(\d+))?(?:-([0-9A-Za-z.]+))?(?:\+(\d+))?$',
  );

  /// Reads a tag or a running version, padding a short tag (`v1.3` is `1.3.0`).
  /// Returns null for junk: `latest`, `1.2.0.3`, `1.2.0+beta`, an empty string.
  static AppVersion? tryParse(String? raw) {
    if (raw == null) return null;
    final Match? match = _pattern.firstMatch(raw.trim());
    if (match == null) return null;
    final int? major = int.tryParse(match.group(1) ?? '');
    final int? minor = int.tryParse(match.group(2) ?? '0');
    final int? patch = int.tryParse(match.group(3) ?? '0');
    final int? build = int.tryParse(match.group(5) ?? '0');
    if (major == null || minor == null || patch == null || build == null) {
      return null;
    }
    return AppVersion(
      major: major,
      minor: minor,
      patch: patch,
      build: build,
      preRelease: match.group(4) ?? '',
    );
  }

  @override
  int compareTo(AppVersion other) {
    final int core = _compareCore(other);
    if (core != 0) return core;
    if (build != other.build) return build.compareTo(other.build);
    if (preRelease.isEmpty && other.preRelease.isEmpty) return 0;
    // A final release outranks any pre-release of the same core.
    if (preRelease.isEmpty) return 1;
    if (other.preRelease.isEmpty) return -1;
    return _comparePreRelease(other.preRelease);
  }

  int _compareCore(AppVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    return patch.compareTo(other.patch);
  }

  int _comparePreRelease(String other) {
    final List<String> mine = preRelease.split('.');
    final List<String> theirs = other.split('.');
    for (int i = 0; i < mine.length && i < theirs.length; i++) {
      final int? left = int.tryParse(mine[i]);
      final int? right = int.tryParse(theirs[i]);
      if (left != null && right != null) {
        if (left != right) return left.compareTo(right);
        continue;
      }
      // A numeric identifier sorts below an alphanumeric one.
      if (left != null) return -1;
      if (right != null) return 1;
      final int text = mine[i].compareTo(theirs[i]);
      if (text != 0) return text;
    }
    return mine.length.compareTo(theirs.length);
  }

  bool isNewerThan(AppVersion other) => compareTo(other) > 0;

  @override
  List<Object?> get props => <Object?>[major, minor, patch, build, preRelease];

  @override
  String toString() {
    final String suffix = preRelease.isEmpty ? '' : '-$preRelease';
    final String meta = build > 0 ? '+$build' : '';
    return '$major.$minor.$patch$suffix$meta';
  }
}
