import 'dart:io';

import '../entities/download_progress.dart';

/// Raised when the user cancels a download, so the caller can tell a cancel
/// from a failure.
class DownloadCancelled implements Exception {
  const DownloadCancelled();
}

/// Fetches a release asset to a file on this machine, and can say what the
/// file's own digest is. SysPulse checks that before it runs anything.
abstract class UpdateDownloader {
  /// Downloads [url] into a temporary file, reporting progress as it goes.
  ///
  /// Stops with [DownloadCancelled] as soon as [isCancelled] turns true, and
  /// throws [HttpException] when the transfer itself fails.
  Future<File> download(
    String url, {
    required void Function(DownloadProgress progress) onProgress,
    required bool Function() isCancelled,
  });

  /// The file's SHA-256, in lower-case hex.
  Future<String> sha256Of(File file);
}
