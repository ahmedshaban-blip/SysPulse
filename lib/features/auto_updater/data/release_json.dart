import 'dart:convert';

import '../domain/entities/app_version.dart';
import '../domain/entities/release_info.dart';

/// Reads GitHub's `releases/latest` body.
///
/// Returns null for a body that is not a release at all: broken JSON, an
/// array, a missing or empty tag. A release with a tag nobody can compare is
/// still returned, with [ReleaseInfo.version] null, so the caller can stay
/// quiet on its own terms.
ReleaseInfo? parseLatestRelease(String body) {
  final Object? payload;
  try {
    payload = jsonDecode(body);
  } on FormatException {
    return null;
  }
  if (payload is! Map<String, Object?>) return null;

  final Object? tag = payload['tag_name'];
  if (tag is! String || tag.trim().isEmpty) return null;

  final Object? notes = payload['body'];
  final Object? page = payload['html_url'];

  return ReleaseInfo(
    tag: tag.trim(),
    version: AppVersion.tryParse(tag),
    notes: notes is String ? notes.trim() : '',
    downloadUrl: _downloadUrl(payload),
    pageUrl: page is String && page.trim().isNotEmpty ? page.trim() : null,
    isPrerelease: payload['prerelease'] == true,
  );
}

/// The installer first (`-setup.exe`), then any other `.exe`, then whatever
/// the first asset is, so a differently named asset still reaches the user.
String? _downloadUrl(Map<String, Object?> payload) {
  final Object? assets = payload['assets'];
  if (assets is! List<Object?>) return null;

  final List<String> urls = <String>[];
  for (final Object? asset in assets) {
    if (asset is! Map<String, Object?>) continue;
    final Object? url = asset['browser_download_url'];
    if (url is String && url.trim().isNotEmpty) urls.add(url.trim());
  }
  if (urls.isEmpty) return null;

  for (final String url in urls) {
    final String lower = url.toLowerCase();
    if (lower.endsWith('.exe') && lower.contains('setup')) return url;
  }
  for (final String url in urls) {
    if (url.toLowerCase().endsWith('.exe')) return url;
  }
  return urls.first;
}
