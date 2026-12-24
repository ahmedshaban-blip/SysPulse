/// One HTTP answer, reduced to what the updater reads.
class ReleaseHttpResponse {
  const ReleaseHttpResponse({required this.statusCode, required this.body});

  final int statusCode;
  final String body;
}

/// The transport, behind a port so every failure path can be tested without a
/// socket. The repository never reaches for `HttpClient` on its own.
abstract class ReleaseHttpClient {
  Future<ReleaseHttpResponse> get(String url, {Map<String, String>? headers});
}
