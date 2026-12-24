import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/features/auto_updater/data/github_release_repository.dart';
import 'package:syspulse/features/auto_updater/data/release_http_client.dart';
import 'package:syspulse/features/auto_updater/domain/entities/release_info.dart';

/// The HTTP transport, faked. No test here touches the network.
class FakeReleaseHttpClient implements ReleaseHttpClient {
  FakeReleaseHttpClient({this.statusCode = 200, this.body = '{}'});

  int statusCode;
  String body;
  Object? error;

  final List<String> urls = <String>[];
  final List<Map<String, String>?> headerSets = <Map<String, String>?>[];

  @override
  Future<ReleaseHttpResponse> get(
    String url, {
    Map<String, String>? headers,
  }) async {
    urls.add(url);
    headerSets.add(headers);
    final Object? failure = error;
    if (failure != null) {
      throw failure;
    }
    return ReleaseHttpResponse(statusCode: statusCode, body: body);
  }
}

const String _latestJson = '{"tag_name":"v1.3.0","body":"Notes.","prerelease":'
    'false,"assets":[{"name":"SysPulse-1.3.0-setup.exe",'
    '"browser_download_url":"https://example.invalid/SysPulse-1.3.0-setup.exe"}]}';

void main() {
  late FakeReleaseHttpClient client;
  late GithubReleaseRepository repository;

  setUp(() {
    client = FakeReleaseHttpClient(body: _latestJson);
    repository = GithubReleaseRepository(client: client);
  });

  test('asks the SysPulse releases/latest endpoint, once, with no auth', () async {
    await repository.fetchLatestRelease();

    expect(client.urls, <String>[
      'https://api.github.com/repos/ahmedshaban-blip/SysPulse/releases/latest',
    ]);
    final Map<String, String>? headers = client.headerSets.single;
    expect(
      headers == null ||
          !headers.keys
              .any((String k) => k.toLowerCase() == 'authorization'),
      isTrue,
      reason: 'the check is anonymous; an auth header would rate-limit '
          'differently and is not part of the spec',
    );
  });

  test('a 200 with a real payload becomes a ReleaseInfo', () async {
    final ReleaseInfo? release = await repository.fetchLatestRelease();

    expect(release, isNotNull);
    expect(release!.tag, 'v1.3.0');
    expect(release.version.toString(), '1.3.0');
    expect(release.downloadUrl, 'https://example.invalid/SysPulse-1.3.0-setup.exe');
  });

  test('a 403 rate limit is a failed check, not an exception', () async {
    client.statusCode = 403;
    client.body = '{"message":"API rate limit exceeded"}';

    expect(await repository.fetchLatestRelease(), isNull);
  });

  test('a 404 is a failed check', () async {
    client.statusCode = 404;

    expect(await repository.fetchLatestRelease(), isNull);
  });

  test('a 200 with malformed JSON is a failed check', () async {
    client.body = '{"tag_name": "v1.3.0",';

    expect(await repository.fetchLatestRelease(), isNull);
  });

  test('being offline is a failed check', () async {
    client.error = const SocketException('Network is unreachable');

    expect(await repository.fetchLatestRelease(), isNull);
  });

  test('a timeout is a failed check', () async {
    client.error = TimeoutException('GitHub did not answer', const Duration(seconds: 10));

    expect(await repository.fetchLatestRelease(), isNull);
  });

  test('any unexpected transport error is swallowed too', () async {
    client.error = const HttpException('connection reset by peer');

    expect(await repository.fetchLatestRelease(), isNull);
  });
}
