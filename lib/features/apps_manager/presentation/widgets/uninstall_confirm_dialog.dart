import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../domain/entities/installed_app.dart';
import 'dialog_primitives.dart';

/// What the user chose in the normal uninstall dialog.
class UninstallChoice {
  const UninstallChoice({required this.allUsers, required this.quiet});

  final bool allUsers;
  final bool quiet;
}

/// Neutral confirmation for a normal app. Store packages get an explicit scope
/// choice instead of a silent default.
Future<UninstallChoice?> showUninstallDialog(
  BuildContext context,
  InstalledApp app,
) async {
  final QuvloxTokens tokens = context.quvlox;
  bool allUsers = false;
  bool quiet = true;

  return showDialog<UninstallChoice>(
    context: context,
    builder: (BuildContext dialogContext) {
      return StatefulBuilder(
        builder: (BuildContext context, StateSetter setState) {
          return AlertDialog(
            title: Row(
              children: <Widget>[
                Icon(Icons.delete_outline_rounded, color: tokens.accent, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text('Uninstall ${app.displayName}?')),
              ],
            ),
            content: SizedBox(
              width: 460,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  DialogKeyValueRow(label: 'PUBLISHER', value: app.publisher.isEmpty ? 'Unknown' : app.publisher),
                  DialogKeyValueRow(label: 'VERSION', value: app.version.isEmpty ? 'Unknown' : app.version),
                  DialogKeyValueRow(label: 'SIZE', value: app.sizeLabel),
                  DialogKeyValueRow(
                    label: 'REMOVAL',
                    value: app.isStoreApp
                        ? 'Store package (Remove-AppxPackage)'
                        : app.productCode != null
                            ? 'MSI · ${app.productCode}'
                            : 'Vendor uninstaller',
                  ),
                  const SizedBox(height: 12),
                  Text(
                    app.isStoreApp
                        ? 'The package is removed from this PC. Your files in the app account stay untouched, and the Store can install it again.'
                        : 'This runs the vendor uninstaller. Anything it leaves behind can be reviewed afterwards.',
                    style: TextStyle(
                      fontSize: 12,
                      color: tokens.textSecondary,
                      height: 1.45,
                    ),
                  ),
                  if (app.isStoreApp) ...<Widget>[
                    const SizedBox(height: 12),
                    DialogScopeOption(
                      label: 'This Windows account only',
                      detail: 'No elevation needed.',
                      selected: !allUsers,
                      onTap: () => setState(() => allUsers = false),
                    ),
                    const SizedBox(height: 6),
                    DialogScopeOption(
                      label: 'All users on this PC',
                      detail: 'Needs administrator rights. Other people lose the app too.',
                      selected: allUsers,
                      onTap: () => setState(() => allUsers = true),
                    ),
                  ] else ...<Widget>[
                    const SizedBox(height: 8),
                    DialogCheckRow(
                      checked: quiet,
                      label: 'Run it quietly where the installer allows it',
                      onTap: () => setState(() => quiet = !quiet),
                    ),
                  ],
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext)
                    .pop(UninstallChoice(allUsers: allUsers, quiet: quiet)),
                style: FilledButton.styleFrom(backgroundColor: tokens.accent),
                child: const Text('Uninstall'),
              ),
            ],
          );
        },
      );
    },
  );
}

