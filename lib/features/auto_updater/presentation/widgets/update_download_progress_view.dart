import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n_fill.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../domain/entities/download_progress.dart';
import '../cubit/update_state.dart';
import '../../domain/services/byte_size.dart';
import '../l10n/update_strings.dart';

/// The download as it happens: how far it has got, how fast, and a way out.
/// Nothing here decides anything; the cubit owns the transfer.
class UpdateDownloadProgressView extends StatelessWidget {
  const UpdateDownloadProgressView({
    super.key,
    required this.state,
    required this.strings,
    required this.onCancel,
  });

  final UpdateState state;
  final UpdateStrings strings;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    final DownloadProgress? progress = state.progress;
    final bool running = state.phase == DownloadPhase.downloading;
    final String detail = progress == null || !running
        ? (state.phase == DownloadPhase.verifying
            ? strings.checkingFile
            : strings.installing)
        : fillTemplate(
            strings.downloadingDetail,
            <String, String>{
              'percent': '${progress.percent}',
              'done': ByteSize.format(progress.received),
              'total': ByteSize.format(progress.total),
              'speed': ByteSize.format(progress.bytesPerSecond.round()),
            },
          );

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  running ? strings.downloading : detail,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: tokens.textSecondary,
                  ),
                ),
              ),
              if (running)
                TextButton(
                  onPressed: onCancel,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 28),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    strings.cancelDownload,
                    style: const TextStyle(fontSize: 11.5),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress == null || progress.total <= 0
                  ? null
                  : progress.fraction,
              minHeight: 6,
              backgroundColor: tokens.surfaceSubtle,
            ),
          ),
          if (running)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                detail,
                style: TextStyle(fontSize: 10.5, color: tokens.textSecondary),
              ),
            ),
        ],
      ),
    );
  }
}
