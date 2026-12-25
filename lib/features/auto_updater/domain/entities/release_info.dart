import 'package:equatable/equatable.dart';

import 'app_version.dart';

/// One published release, as the dialog and the cubit need it.
class ReleaseInfo extends Equatable {
  const ReleaseInfo({
    required this.tag,
    required this.version,
    required this.notes,
    this.downloadUrl,
    this.assetSize,
    this.assetDigest,
    this.pageUrl,
    this.isPrerelease = false,
  });

  final String tag;

  /// Null when the tag is not a version this app can compare.
  final AppVersion? version;

  final String notes;

  /// The installer asset, or null when the release published none.
  final String? downloadUrl;

  /// What the release says the asset weighs, and its published digest. Both
  /// are how a download proves itself before anything runs.
  final int? assetSize;
  final String? assetDigest;

  /// The release page, for a "what changed" link that is not the installer.
  final String? pageUrl;

  final bool isPrerelease;

  bool get hasDownload => downloadUrl != null && downloadUrl!.trim().isNotEmpty;

  @override
  List<Object?> get props =>
      <Object?>[
        tag,
        version,
        notes,
        downloadUrl,
        assetSize,
        assetDigest,
        pageUrl,
        isPrerelease,
      ];
}
