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
    downloadUrl: _asset(payload)?.url,
    assetSize: _asset(payload)?.size,
    assetDigest: _asset(payload)?.digest,
    pageUrl: page is String && page.trim().isNotEmpty ? page.trim() : null,
    isPrerelease: payload['prerelease'] == true,
  );
}

/// Reads the static `latest.json` the release workflow publishes.
///
/// It is the same release in a smaller shape: no assets array, no page URL,
/// and the installer's own size and digest written out. Returns null for
/// anything that is not that shape, so a half-written file falls back to the
/// API instead of being shown to the user.
ReleaseInfo? parseStaticReleaseFeed(String body) {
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
  final Object? download = payload['download_url'];
  if (download is! String || download.trim().isEmpty) return null;
  final Object? size = payload['asset_size'];
  final Object? digest = payload['asset_digest'];
  final Object? version = payload['version'];

  return ReleaseInfo(
    tag: tag.trim(),
    // The feed's own version field is the release's, but the tag is what this
    // app compares, so the tag wins and the field is only a cross-check.
    version: AppVersion.tryParse(
      tag.trim().isEmpty && version is String ? version.trim() : tag.trim(),
    ),
    notes: notes is String ? notes.trim() : '',
    downloadUrl: download.trim(),
    assetSize: size is int && size > 0 ? size : null,
    assetDigest: digest is String && digest.trim().isNotEmpty
        ? digest.trim()
        : null,
    isPrerelease: payload['prerelease'] == true,
  );
}

/// One asset, with the size and digest the release published for it.
typedef _Asset = ({String url, int? size, String? digest});

/// The installer first (`-setup.exe`), then any other `.exe`, then whatever
/// the first asset is, so a differently named asset still reaches the user.
_Asset? _asset(Map<String, Object?> payload) {
  final Object? assets = payload['assets'];
  if (assets is! List<Object?>) return null;

  final List<_Asset> found = <_Asset>[];
  for (final Object? asset in assets) {
    if (asset is! Map<String, Object?>) continue;
    final Object? url = asset['browser_download_url'];
    if (url is! String || url.trim().isEmpty) continue;
    final Object? size = asset['size'];
    final Object? digest = asset['digest'];
    found.add((
      url: url.trim(),
      size: size is int && size > 0 ? size : null,
      digest: digest is String && digest.trim().isNotEmpty
          ? digest.trim()
          : null,
    ));
  }
  if (found.isEmpty) return null;

  for (final _Asset asset in found) {
    final String lower = asset.url.toLowerCase();
    if (lower.endsWith('.exe') && lower.contains('setup')) return asset;
  }
  for (final _Asset asset in found) {
    if (asset.url.toLowerCase().endsWith('.exe')) return asset;
  }
  return found.first;
}
