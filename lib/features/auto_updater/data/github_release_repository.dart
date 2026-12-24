import '../domain/entities/release_info.dart';
import '../domain/repositories/release_repository.dart';
import 'release_http_client.dart';
import 'release_json.dart';

/// Reads SysPulse's newest release from the public GitHub API.
///
/// The request is anonymous on purpose: no token to leak, and a rate limit
/// shared with nothing else this app does. Every failure ends in null.
class GithubReleaseRepository implements ReleaseRepository {
  GithubReleaseRepository({
    required ReleaseHttpClient client,
    this.endpoint = latestReleaseUrl,
  }) : _client = client;

  static const String latestReleaseUrl =
      'https://api.github.com/repos/ahmedshaban-blip/SysPulse/releases/latest';

  final ReleaseHttpClient _client;
  final String endpoint;

  @override
  Future<ReleaseInfo?> fetchLatestRelease() async {
    try {
      final ReleaseHttpResponse response = await _client.get(
        endpoint,
        headers: const <String, String>{
          'User-Agent': 'SysPulse-Updater',
          'Accept': 'application/vnd.github+json',
          'X-GitHub-Api-Version': '2022-11-28',
        },
      );
      if (response.statusCode != 200) return null;
      return parseLatestRelease(response.body);
    } catch (_) {
      // Offline, rate limited, DNS, timeout: all of it is "nothing to say".
      return null;
    }
  }
}
