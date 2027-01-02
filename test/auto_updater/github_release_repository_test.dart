import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/features/auto_updater/data/github_release_repository.dart';
import 'package:syspulse/features/auto_updater/data/release_http_client.dart';
import 'package:syspulse/features/auto_updater/domain/entities/release_info.dart';

/// The HTTP transport, faked, and routed by URL so the static feed and the API
/// can answer differently in the same test. No test here touches the network.
class FakeReleaseHttpClient implements ReleaseHttpClient {
  FakeReleaseHttpClient({this.statusCode = 200, this.body = '{}'});

  /// What an unrouted URL answers.
  int statusCode;
  String body;
  Object? error;

  /// Per-URL answers, which is how the two endpoints are told apart.
  final Map<String, ReleaseHttpResponse> byUrl = <String, ReleaseHttpResponse>{};
  final Map<String, Object> errorsByUrl = <String, Object>{};

  final List<String> urls = <String>[];
  final List<Map<String, String>?> headerSets = <Map<String, String>?>[];

  @override
  Future<ReleaseHttpResponse> get(
    String url, {
    Map<String, String>? headers,
  }) async {
    urls.add(url);
    headerSets.add(headers);
    final Object? routed = errorsByUrl[url];
    if (routed != null) throw routed;
    final ReleaseHttpResponse? answer = byUrl[url];
    if (answer != null) return answer;
    final Object? failure = error;
    if (failure != null) throw failure;
    return ReleaseHttpResponse(statusCode: statusCode, body: body);
  }
}

const String _feedUrl = GithubReleaseRepository.staticFeedUrl;
const String _apiUrl =
    'https://api.github.com/repos/ahmedshaban-blip/SysPulse/releases/latest';

const String _apiBody = '{"tag_name":"v1.3.0","body":"Notes.","prerelease":'
    'false,"assets":[{"name":"SysPulse-1.3.0-setup.exe",'
    '"browser_download_url":"https://example.invalid/SysPulse-1.3.0-setup.exe"}]}';

const String _feedBody = '{"tag_name":"v1.4.0","version":"1.4.0","body":"",'
    '"prerelease":false,'
    '"download_url":"https://example.invalid/SysPulse-Setup-v1.4.0-win64.exe",'
    '"asset_size":12156539,"asset_digest":"sha256:abc"}';

void main() {
  late FakeReleaseHttpClient client;
  late GithubReleaseRepository repository;

  setUp(() {
    client = FakeReleaseHttpClient();
    repository = GithubReleaseRepository(client: client);
  });

  test('the static feed is asked first, anonymously', () async {
    client.byUrl[_feedUrl] = const ReleaseHttpResponse(
      statusCode: 200,
      body: _feedBody,
    );

    await repository.fetchLatestRelease();

    expect(client.urls.first, _feedUrl);
    expect(client.urls, <String>[_feedUrl],
        reason: 'a good feed means the API is never touched');
    final Map<String, String>? headers = client.headerSets.first;
    expect(
      headers == null ||
          !headers.keys.any((String k) => k.toLowerCase() == 'authorization'),
      isTrue,
      reason: 'the check is anonymous; an auth header would rate-limit '
          'differently and is not part of the spec',
    );
  });

  test('a good feed becomes the release, size and digest included', () async {
    client.byUrl[_feedUrl] = const ReleaseHttpResponse(
      statusCode: 200,
      body: _feedBody,
    );

    final ReleaseInfo? release = await repository.fetchLatestRelease();

    expect(release, isNotNull);
    expect(release!.tag, 'v1.4.0');
    expect(release.version.toString(), '1.4.0');
    expect(release.downloadUrl,
        'https://example.invalid/SysPulse-Setup-v1.4.0-win64.exe');
    expect(release.assetSize, 12156539);
    expect(release.assetDigest, 'sha256:abc');
  });

  test('a missing feed falls back to the API', () async {
    client.byUrl[_feedUrl] =
        const ReleaseHttpResponse(statusCode: 404, body: 'Not Found');
    client.byUrl[_apiUrl] =
        const ReleaseHttpResponse(statusCode: 200, body: _apiBody);

    final ReleaseInfo? release = await repository.fetchLatestRelease();

    expect(client.urls, <String>[_feedUrl, _apiUrl]);
    expect(release?.tag, 'v1.3.0');
  });

  test('a malformed feed falls back to the API', () async {
    client.byUrl[_feedUrl] =
        const ReleaseHttpResponse(statusCode: 200, body: '{"tag_name": "v1.4');
    client.byUrl[_apiUrl] =
        const ReleaseHttpResponse(statusCode: 200, body: _apiBody);

    expect((await repository.fetchLatestRelease())?.tag, 'v1.3.0');
    expect(client.urls, <String>[_feedUrl, _apiUrl]);
  });

  test('a feed with no installer falls back to the API', () async {
    client.byUrl[_feedUrl] = const ReleaseHttpResponse(
      statusCode: 200,
      body: '{"tag_name":"v1.4.0","version":"1.4.0","prerelease":false}',
    );
    client.byUrl[_apiUrl] =
        const ReleaseHttpResponse(statusCode: 200, body: _apiBody);

    expect((await repository.fetchLatestRelease())?.tag, 'v1.3.0');
  });

  test('a feed that offers a prerelease falls back to the API', () async {
    client.byUrl[_feedUrl] = const ReleaseHttpResponse(
      statusCode: 200,
      body: '{"tag_name":"v1.4.0","version":"1.4.0","prerelease":true,'
          '"download_url":"https://example.invalid/x.exe"}',
    );
    client.byUrl[_apiUrl] =
        const ReleaseHttpResponse(statusCode: 200, body: _apiBody);

    expect((await repository.fetchLatestRelease())?.tag, 'v1.3.0');
  });

  test('a feed that times out falls back to the API', () async {
    client.errorsByUrl[_feedUrl] =
        TimeoutException('feed too slow', const Duration(seconds: 5));
    client.byUrl[_apiUrl] =
        const ReleaseHttpResponse(statusCode: 200, body: _apiBody);

    expect((await repository.fetchLatestRelease())?.tag, 'v1.3.0');
    expect(client.urls, <String>[_feedUrl, _apiUrl]);
  });

  test('a 403 rate limit on the API is a failed check, not an exception',
      () async {
    client.statusCode = 403;
    client.body = '{"message":"API rate limit exceeded"}';

    expect(await repository.fetchLatestRelease(), isNull);
    expect(repository.lastFailureReason, contains('403'));
  });

  test('a 404 everywhere is a failed check', () async {
    client.statusCode = 404;

    expect(await repository.fetchLatestRelease(), isNull);
  });

  test('being offline is a failed check', () async {
    client.error = const SocketException('Network is unreachable');

    expect(await repository.fetchLatestRelease(), isNull);
  });

  test('a timeout on both endpoints is a failed check', () async {
    client.error =
        TimeoutException('nothing answered', const Duration(seconds: 10));

    expect(await repository.fetchLatestRelease(), isNull);
  });

  test('any unexpected transport error is swallowed too', () async {
    client.error = const HttpException('connection reset by peer');

    expect(await repository.fetchLatestRelease(), isNull);
  });
}
