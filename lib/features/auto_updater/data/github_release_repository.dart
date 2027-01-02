import '../domain/entities/release_info.dart';
import '../domain/repositories/release_diagnostics.dart';
import '../domain/repositories/release_repository.dart';
import 'release_http_client.dart';
import 'release_json.dart';

/// Reads SysPulse's newest release.
///
/// The static feed first: `latest.json` on the `updates` branch, written by the
/// release workflow on every version tag. It is a plain file on a CDN, so a
/// check every minute from every machine costs nothing and never touches
/// GitHub's 60-an-hour anonymous API limit. The API stays as the fallback for a
/// feed that is missing, stale, or not what it should be, so the updater still
/// works on the day the branch is broken.
///
/// Every request is anonymous: no token to leak. Every failure ends in null.
class GithubReleaseRepository implements ReleaseRepository, ReleaseDiagnostics {
  GithubReleaseRepository({
    required ReleaseHttpClient client,
    this.endpoint = latestReleaseUrl,
  }) : _client = client;

  static const String latestReleaseUrl =
      'https://api.github.com/repos/ahmedshaban-blip/SysPulse/releases/latest';

  /// The static feed: a raw file on its own branch, off the API entirely.
  static const String staticFeedUrl =
      'https://raw.githubusercontent.com/ahmedshaban-blip/SysPulse/updates/latest.json';

  /// A feed that has not answered by now is treated as missing, so a slow
  /// network costs the launch a few seconds and then falls back.
  static const Duration staticFeedTimeout = Duration(seconds: 5);

  final ReleaseHttpClient _client;
  final String endpoint;

  /// The sentence the settings screen shows after a failed manual check.
  @override
  String? lastFailureReason;

  @override
  Future<ReleaseInfo?> fetchLatestRelease() async {
    lastFailureReason = null;
    final ReleaseInfo? feed = await _fetchStaticFeed();
    if (feed != null) return feed;
    return _fetchApi();
  }

  /// The static feed, or null when it is missing, slow, malformed, or offers a
  /// prerelease, which is when the API gets asked instead.
  Future<ReleaseInfo?> _fetchStaticFeed() async {
    try {
      final ReleaseHttpResponse response = await _client
          .get(
            staticFeedUrl,
            headers: const <String, String>{
              'User-Agent': 'SysPulse-Updater',
              'Cache-Control': 'no-cache',
            },
          )
          .timeout(staticFeedTimeout);
      if (response.statusCode != 200) return null;
      final ReleaseInfo? release = parseStaticReleaseFeed(response.body);
      if (release == null || release.isPrerelease || release.version == null) {
        return null;
      }
      return release;
    } on Object {
      // Offline, DNS, timeout: fall through to the API, which explains itself.
      return null;
    }
  }

  Future<ReleaseInfo?> _fetchApi() async {
    try {
      final ReleaseHttpResponse response = await _client.get(
        endpoint,
        headers: const <String, String>{
          'User-Agent': 'SysPulse-Updater',
          'Accept': 'application/vnd.github+json',
          'X-GitHub-Api-Version': '2022-11-28',
        },
      );
      if (response.statusCode == 404) {
        lastFailureReason =
            'GitHub has no published release for SysPulse yet (404).';
        return null;
      }
      if (response.statusCode == 403) {
        lastFailureReason =
            'GitHub refused the request (403). The hourly limit for anonymous '
            'checks may have been reached.';
        return null;
      }
      if (response.statusCode != 200) {
        lastFailureReason = 'GitHub answered with HTTP ${response.statusCode}.';
        return null;
      }
      final ReleaseInfo? release = parseLatestRelease(response.body);
      if (release == null) {
        lastFailureReason = 'GitHub answered, but not with a release SysPulse '
            'could read.';
      }
      return release;
    } catch (error) {
      // Offline, DNS, timeout: still nothing to say in the dialog, but a manual
      // check is allowed to explain itself.
      lastFailureReason = 'Could not reach GitHub: $error';
      return null;
    }
  }
}
