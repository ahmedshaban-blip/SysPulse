import 'package:flutter/material.dart';

import '../../../../core/theme/quvlox_tokens.dart';
import '../../domain/entities/installed_app.dart';
import 'dialog_blocks.dart';
import 'dialog_primitives.dart';

/// What the user accepted in the hard gate.
class SystemRemovalChoice {
  const SystemRemovalChoice({
    required this.createRestorePoint,
    required this.reviewLeftovers,
  });

  final bool createRestorePoint;
  final bool reviewLeftovers;
}

/// The hard gate for a system component: a typed name, an explicit
/// acknowledgement, and a restore point on by default. There is no one-click
/// path through this dialog.
Future<SystemRemovalChoice?> showSystemRemovalDialog(
  BuildContext context,
  InstalledApp app,
) async {
  final QuvloxTokens tokens = context.quvlox;
  final TextEditingController controller = TextEditingController();
  bool restorePoint = true;
  bool reviewLeftovers = false;
  bool acknowledged = false;
  String typed = '';

  final SystemRemovalChoice? result = await showDialog<SystemRemovalChoice>(
    context: context,
    builder: (BuildContext dialogContext) {
      return StatefulBuilder(
        builder: (BuildContext context, StateSetter setState) {
          final bool nameMatches = typed.trim().toLowerCase() ==
              app.displayName.trim().toLowerCase();
          return AlertDialog(
            title: Row(
              children: <Widget>[
                Icon(Icons.gpp_maybe_outlined, color: tokens.error, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text('Remove ${app.displayName}?')),
              ],
            ),
            content: SizedBox(
              width: 500,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    DialogWarningBox(
                      title: 'WHAT THIS CAN BREAK',
                      body: app.isStoreApp
                          ? 'This package ships with Windows. Removing it can take a shell feature or the Store with it.'
                          : 'Other programs can stop launching if they depend on this component. Windows does not put it back by itself.',
                    ),
                    const SizedBox(height: 10),
                    DialogKeyValueRow(
                      label: 'PUBLISHER',
                      value: app.publisher.isEmpty ? 'Unknown' : app.publisher,
                    ),
                    DialogKeyValueRow(
                      label: 'VERSION',
                      value: app.version.isEmpty ? 'Unknown' : app.version,
                    ),
                    DialogKeyValueRow(label: 'SIZE', value: app.sizeLabel),
                    const SizedBox(height: 8),
                    DialogCheckRow(
                      checked: restorePoint,
                      label: 'Create a restore point first (needs System Protection)',
                      onTap: () => setState(() => restorePoint = !restorePoint),
                    ),
                    const SizedBox(height: 6),
                    DialogCheckRow(
                      checked: reviewLeftovers,
                      label: 'Review leftover files and registry keys afterwards',
                      onTap: () => setState(() => reviewLeftovers = !reviewLeftovers),
                    ),
                    const SizedBox(height: 6),
                    DialogCheckRow(
                      checked: acknowledged,
                      label:
                          'I understand this component belongs to Windows and removing it can break it.',
                      onTap: () => setState(() => acknowledged = !acknowledged),
                    ),
                    const SizedBox(height: 12),
                    DialogTypedConfirmation(
                      label: 'Type the name to confirm: ${app.displayName}',
                      hint: app.displayName,
                      controller: controller,
                      onChanged: (String value) => setState(() => typed = value),
                    ),
                  ],
                ),
              ),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: nameMatches && acknowledged
                    ? () => Navigator.of(dialogContext).pop(
                          SystemRemovalChoice(
                            createRestorePoint: restorePoint,
                            reviewLeftovers: reviewLeftovers,
                          ),
                        )
                    : null,
                style: FilledButton.styleFrom(backgroundColor: tokens.error),
                child: const Text('Remove permanently'),
              ),
            ],
          );
        },
      );
    },
  );
  controller.dispose();
  return result;
}
