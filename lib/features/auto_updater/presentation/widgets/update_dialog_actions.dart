import 'package:flutter/material.dart';

import '../../../../core/theme/quvlox_tokens.dart';

/// The three answers to the update dialog. Purely presentation: the dialog
/// owns what each one does.
class UpdateDialogActions extends StatelessWidget {
  const UpdateDialogActions({
    super.key,
    required this.onDownload,
    required this.onLater,
    required this.onSkip,
    this.isBusy = false,
  });

  final VoidCallback? onDownload;
  final VoidCallback onLater;
  final VoidCallback onSkip;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    return OverflowBar(
      alignment: MainAxisAlignment.end,
      overflowSpacing: 4,
      children: <Widget>[
        TextButton(
          onPressed: isBusy ? null : onLater,
          child: const Text('Later'),
        ),
        TextButton(
          onPressed: isBusy ? null : onSkip,
          child: const Text('Skip this version'),
        ),
        FilledButton.icon(
          onPressed: isBusy ? null : onDownload,
          icon: isBusy
              ? SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: tokens.onPrimary,
                  ),
                )
              : const Icon(Icons.download, size: 16),
          label: const Text('Download'),
        ),
      ],
    );
  }
}
