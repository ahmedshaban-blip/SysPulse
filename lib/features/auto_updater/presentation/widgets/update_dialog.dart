import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/app_strings_context.dart';
import '../../../../core/l10n/l10n_fill.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../l10n/update_strings.dart';
import '../../domain/entities/release_info.dart';
import '../cubit/update_cubit.dart';
import '../cubit/update_state.dart';
import 'update_dialog_actions.dart';
import 'update_download_progress_view.dart';
import 'update_release_notes_view.dart';
import 'update_version_headline.dart';

/// Puts the update dialog on screen. Nothing here downloads or installs.
Future<void> showUpdateDialog(BuildContext context, ReleaseInfo release) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext dialogContext) => UpdateDialog(release: release),
  );
}

class UpdateDialog extends StatefulWidget {
  const UpdateDialog({super.key, required this.release});

  final ReleaseInfo release;

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  bool _busy = false;
  String? _error;

  UpdateCubit get _cubit => context.read<UpdateCubit>();

  void _close() {
    _cubit.closeDialog();
    Navigator.of(context).pop();
  }

  Future<void> _download() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    await _cubit.downloadAndInstall();
    if (!mounted) return;
    final UpdateState result = _cubit.state;
    if (result.phase == DownloadPhase.installing ||
        result.status == UpdateStatus.dismissed) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _busy = false;
      _error = _messageFor(result, UpdateStrings.of(languageOf(context)));
    });
  }

  /// Every failure as one plain sentence, chosen here rather than built in the
  /// cubit, so the words follow the language on screen.
  String _messageFor(UpdateState state, UpdateStrings strings) {
    switch (state.phase) {
      case DownloadPhase.cancelled:
        return strings.downloadCancelled;
      case DownloadPhase.failed:
        switch (state.downloadFailure) {
          case DownloadFailure.digest:
            return strings.failedDigest;
          case DownloadFailure.size:
            return strings.failedSize;
          case DownloadFailure.launch:
            return strings.failedLaunch;
          case DownloadFailure.download:
          case DownloadFailure.none:
            return _plain(fillTemplate(
              strings.downloadFailed,
              <String, String>{'error': ''},
            ));
        }
      case DownloadPhase.none:
      case DownloadPhase.downloading:
      case DownloadPhase.verifying:
      case DownloadPhase.installing:
        return strings.browserBlocked;
    }
  }

  String _plain(String text) => text.replaceAll(RegExp(r'[:\s]+$'), '.');

  Future<void> _later() async {
    await _cubit.snooze();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _skip() async {
    await _cubit.skipVersion();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    final UpdateStrings strings = UpdateStrings.of(languageOf(context));
    final String newVersion =
        widget.release.version?.toString() ?? widget.release.tag;
    return AlertDialog(
      title: Row(
        children: <Widget>[
          Icon(Icons.system_update_alt, size: 20, color: tokens.primary),
          const SizedBox(width: 8),
          Expanded(child: Text(strings.availableTitle)),
          IconButton(
            onPressed: _busy ? null : _close,
            icon: const Icon(Icons.close, size: 18),
            tooltip: strings.notNow,
          ),
        ],
      ),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            UpdateVersionHeadline(
              runningVersion: _cubit.currentVersion,
              newVersion: newVersion,
            ),
            const SizedBox(height: 14),
            Text(
              strings.whatsNew,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: tokens.textSecondary,
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(height: 6),
            UpdateReleaseNotesView(
              notes: widget.release.notes,
              strings: strings,
            ),
            BlocBuilder<UpdateCubit, UpdateState>(
              builder: (BuildContext context, UpdateState state) {
                if (state.phase == DownloadPhase.none) {
                  return const SizedBox.shrink();
                }
                return UpdateDownloadProgressView(
                  state: state,
                  strings: strings,
                  onCancel: _cubit.cancelDownload,
                );
              },
            ),
            if (!widget.release.hasDownload) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                strings.noInstaller,
                style: TextStyle(fontSize: 12, color: tokens.textSecondary),
              ),
            ],
            if (_error != null) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: TextStyle(fontSize: 12, color: tokens.error),
              ),
            ],
          ],
        ),
      ),
      actions: <Widget>[
        UpdateDialogActions(
          isBusy: _busy,
          onDownload: widget.release.hasDownload ? _download : null,
          onLater: _later,
          onSkip: _skip,
        ),
      ],
    );
  }
}
