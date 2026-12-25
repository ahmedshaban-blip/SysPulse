import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import '../domain/entities/download_progress.dart';
import '../domain/repositories/update_downloader.dart';

/// Downloads the installer to the temp folder, following GitHub's redirect to
/// its storage host, and reports progress while it writes.
class HttpUpdateDownloader implements UpdateDownloader {
  HttpUpdateDownloader({HttpClient? client, Directory? directory})
      : _client = client ?? HttpClient(),
        _directory = directory;

  final HttpClient _client;
  final Directory? _directory;

  static const Duration _progressEvery = Duration(milliseconds: 200);

  @override
  Future<File> download(
    String url, {
    required void Function(DownloadProgress progress) onProgress,
    required bool Function() isCancelled,
  }) async {
    final Uri? target = Uri.tryParse(url);
    if (target == null || !target.hasScheme) {
      throw const HttpException('the release gave no usable download address');
    }

    final Directory directory =
        _directory ?? Directory.systemTemp.createTempSync('syspulse_update');
    await directory.create(recursive: true);
    final File file = File(p.join(directory.path, _fileNameFor(target)));
    if (await file.exists()) await file.delete();

    final HttpClientRequest request = await _client.getUrl(target);
    request.followRedirects = true;
    final HttpClientResponse response = await request.close();
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException(
        'the download answered ${response.statusCode}',
        uri: target,
      );
    }

    final int total = response.contentLength > 0
        ? response.contentLength
        : 0;
    final IOSink sink = file.openWrite();
    final Stopwatch clock = Stopwatch()..start();
    int received = 0;
    Duration lastReport = Duration.zero;

    try {
      await for (final List<int> chunk in response) {
        if (isCancelled()) throw const DownloadCancelled();
        sink.add(chunk);
        received += chunk.length;
        final Duration elapsed = clock.elapsed;
        if (elapsed - lastReport >= _progressEvery) {
          lastReport = elapsed;
          final double seconds = elapsed.inMilliseconds / 1000;
          onProgress(DownloadProgress(
            received: received,
            total: total,
            bytesPerSecond: seconds <= 0 ? 0 : received / seconds,
          ));
        }
      }
    } finally {
      await sink.flush();
      await sink.close();
    }

    if (isCancelled()) {
      if (await file.exists()) await file.delete();
      throw const DownloadCancelled();
    }

    onProgress(DownloadProgress(received: received, total: total));
    return file;
  }

  @override
  Future<String> sha256Of(File file) async {
    final Digest digest = await sha256.bind(file.openRead()).first;
    return digest.toString();
  }

  /// The asset's own name, so the file he runs is named what the release
  /// called it rather than a temporary name.
  String _fileNameFor(Uri target) {
    final String name = p.url.basename(target.path);
    if (name.isEmpty || !name.contains('.')) return 'syspulse-setup.exe';
    return name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
  }
}
