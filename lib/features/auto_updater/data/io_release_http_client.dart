import 'dart:convert';
import 'dart:io';

import 'release_http_client.dart';

/// The real transport: one GET, a hard timeout, and no certificate games.
class IoReleaseHttpClient implements ReleaseHttpClient {
  const IoReleaseHttpClient({this.timeout = const Duration(seconds: 8)});

  /// GitHub answers in well under a second. A launch must not wait longer.
  final Duration timeout;

  @override
  Future<ReleaseHttpResponse> get(
    String url, {
    Map<String, String>? headers,
  }) async {
    final HttpClient client = HttpClient()..connectionTimeout = timeout;
    try {
      final HttpClientRequest request = await client.getUrl(Uri.parse(url));
      headers?.forEach((String name, String value) {
        request.headers.set(name, value);
      });
      final HttpClientResponse response =
          await request.close().timeout(timeout);
      final String body =
          await response.transform(utf8.decoder).join().timeout(timeout);
      return ReleaseHttpResponse(statusCode: response.statusCode, body: body);
    } finally {
      client.close(force: true);
    }
  }
}
