import 'package:flutter/material.dart';

import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/l10n/app_strings_context.dart';
import '../../../../core/l10n/l10n_fill.dart';
import '../l10n/apps_strings.dart';
import '../../domain/entities/installed_app.dart';
import 'dialog_blocks.dart';
import 'dialog_primitives.dart';

/// What the user accepted in the hard gate.
class SystemRemovalChoice {
  const SystemRemovalChoice({required this.reviewLeftovers});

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
  bool reviewLeftovers = false;
  bool acknowledged = false;
  String typed = '';

  final SystemRemovalChoice? result = await showDialog<SystemRemovalChoice>(
    context: context,
    builder: (BuildContext dialogContext) {
      return StatefulBuilder(
        builder: (BuildContext context, StateSetter setState) {
          final AppsStrings strings = AppsStrings.of(languageOf(context));
          final bool nameMatches = typed.trim().toLowerCase() ==
              app.displayName.trim().toLowerCase();
          return AlertDialog(
            title: Row(
              children: <Widget>[
                Icon(Icons.gpp_maybe_outlined, color: tokens.error, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    fillTemplate(strings.removeTitle, <String, String>{
                      'app': app.displayName,
                    }),
                  ),
                ),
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
                      title: strings.whatCanBreak,
                      body: app.isStoreApp
                          ? strings.shipsWithWindows
                          : strings.otherPrograms,
                    ),
                    const SizedBox(height: 10),
                    DialogKeyValueRow(
                      label: strings.publisherLabel,
                      value: app.publisher.isEmpty
                          ? strings.unknown
                          : app.publisher,
                    ),
                    DialogKeyValueRow(
                      label: strings.versionLabel,
                      value:
                          app.version.isEmpty ? strings.unknown : app.version,
                    ),
                    DialogKeyValueRow(
                        label: strings.sizeLabel, value: app.sizeLabel),
                    const SizedBox(height: 8),
                    DialogRequirementRow(label: strings.restorePointNote),
                    const SizedBox(height: 8),
                    DialogCheckRow(
                      checked: reviewLeftovers,
                      label: strings.reviewLeftovers,
                      onTap: () =>
                          setState(() => reviewLeftovers = !reviewLeftovers),
                    ),
                    const SizedBox(height: 6),
                    DialogCheckRow(
                      checked: acknowledged,
                      label: strings.understandCheckbox,
                      onTap: () => setState(() => acknowledged = !acknowledged),
                    ),
                    const SizedBox(height: 12),
                    DialogTypedConfirmation(
                      label:
                          fillTemplate(strings.typeToConfirm, <String, String>{
                        'app': app.displayName,
                      }),
                      hint: app.displayName,
                      controller: controller,
                      onChanged: (String value) =>
                          setState(() => typed = value),
                    ),
                  ],
                ),
              ),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(strings.cancel),
              ),
              FilledButton(
                onPressed: nameMatches && acknowledged
                    ? () => Navigator.of(dialogContext).pop(
                          SystemRemovalChoice(
                            reviewLeftovers: reviewLeftovers,
                          ),
                        )
                    : null,
                style: FilledButton.styleFrom(backgroundColor: tokens.error),
                child: Text(strings.removePermanently),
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
