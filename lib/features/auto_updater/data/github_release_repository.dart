import '../domain/entities/release_info.dart';
import '../domain/repositories/release_diagnostics.dart';
import '../domain/repositories/release_repository.dart';
import 'release_http_client.dart';
import 'release_json.dart';

/// Reads SysPulse's newest release from the public GitHub API.
///
/// The request is anonymous on purpose: no token to leak, and a rate limit
/// shared with nothing else this app does. Every failure ends in null.
class GithubReleaseRepository implements ReleaseRepository, ReleaseDiagnostics {
  GithubReleaseRepository({
    required ReleaseHttpClient client,
    this.endpoint = latestReleaseUrl,
  }) : _client = client;

  static const String latestReleaseUrl =
      'https://api.github.com/repos/ahmedshaban-blip/SysPulse/releases/latest';

  final ReleaseHttpClient _client;
  final String endpoint;

  /// The sentence the settings screen shows after a failed manual check.
  @override
  String? lastFailureReason;

  @override
  Future<ReleaseInfo?> fetchLatestRelease() async {
    lastFailureReason = null;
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
        lastFailureReason =
            'GitHub answered with HTTP ${response.statusCode}.';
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
