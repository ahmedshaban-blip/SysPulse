import '../entities/release_info.dart';

/// Where the newest published release comes from.
///
/// A failed check returns null and never throws, so the app can treat offline,
/// rate-limited and "no release yet" exactly the same: say nothing.
abstract class ReleaseRepository {
  Future<ReleaseInfo?> fetchLatestRelease();
}
