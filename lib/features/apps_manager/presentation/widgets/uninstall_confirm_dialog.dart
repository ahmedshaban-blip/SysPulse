import 'package:flutter/material.dart';

import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/l10n/app_strings_context.dart';
import '../../../../core/l10n/l10n_fill.dart';
import '../l10n/apps_strings.dart';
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
          final AppsStrings strings = AppsStrings.of(languageOf(context));
          return AlertDialog(
            title: Row(
              children: <Widget>[
                Icon(Icons.delete_outline_rounded,
                    color: tokens.accent, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    fillTemplate(strings.uninstallTitle, <String, String>{
                      'app': app.displayName,
                    }),
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: 460,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  DialogKeyValueRow(
                      label: strings.publisherLabel,
                      value: app.publisher.isEmpty
                          ? strings.unknown
                          : app.publisher),
                  DialogKeyValueRow(
                      label: strings.versionLabel,
                      value:
                          app.version.isEmpty ? strings.unknown : app.version),
                  DialogKeyValueRow(
                      label: strings.sizeLabel, value: app.sizeLabel),
                  DialogKeyValueRow(
                    label: strings.removalLabel,
                    value: app.isStoreApp
                        ? strings.storePackage
                        : app.productCode != null
                            ? fillTemplate(strings.msiPackage, <String, String>{
                                'code': '${app.productCode}',
                              })
                            : strings.vendorUninstaller,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    app.isStoreApp
                        ? strings.storeRemovalNote
                        : strings.vendorRemovalNote,
                    style: TextStyle(
                      fontSize: 12,
                      color: tokens.textSecondary,
                      height: 1.45,
                    ),
                  ),
                  if (app.isStoreApp) ...<Widget>[
                    const SizedBox(height: 12),
                    DialogScopeOption(
                      label: strings.scopeThisAccount,
                      detail: strings.scopeThisAccountDetail,
                      selected: !allUsers,
                      onTap: () => setState(() => allUsers = false),
                    ),
                    const SizedBox(height: 6),
                    DialogScopeOption(
                      label: strings.scopeAllUsers,
                      detail: strings.scopeAllUsersDetail,
                      selected: allUsers,
                      onTap: () => setState(() => allUsers = true),
                    ),
                  ] else ...<Widget>[
                    const SizedBox(height: 8),
                    DialogCheckRow(
                      checked: quiet,
                      label: strings.quietRun,
                      onTap: () => setState(() => quiet = !quiet),
                    ),
                  ],
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(strings.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext)
                    .pop(UninstallChoice(allUsers: allUsers, quiet: quiet)),
                style: FilledButton.styleFrom(backgroundColor: tokens.accent),
                child: Text(strings.uninstall),
              ),
            ],
          );
        },
      );
    },
  );
}
