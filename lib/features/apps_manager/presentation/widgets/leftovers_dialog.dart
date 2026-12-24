import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/l10n/app_strings_context.dart';
import '../../../../core/l10n/l10n_fill.dart';
import '../l10n/apps_strings.dart';
import '../l10n/apps_strings_en.dart';
import '../../domain/entities/installed_app.dart';
import '../../domain/entities/leftover_item.dart';

/// Review step after an uninstall: nothing is deleted unless it is ticked here
/// and the user presses Delete.
Future<List<LeftoverItem>?> showLeftoversDialog(
  BuildContext context, {
  required InstalledApp app,
  required List<LeftoverItem> items,
}) async {
  final QuvloxTokens tokens = context.quvlox;
  final Set<String> selected = items.map((LeftoverItem i) => i.path).toSet();

  return showDialog<List<LeftoverItem>>(
    context: context,
    builder: (BuildContext dialogContext) {
      final AppsStrings strings = AppsStrings.of(languageOf(dialogContext));
      return StatefulBuilder(
        builder: (BuildContext context, StateSetter setState) {
          return AlertDialog(
            title: Row(
              children: <Widget>[
                Icon(Icons.cleaning_services_outlined,
                    color: tokens.primary, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    fillTemplate(strings.leftoverTitle, <String, String>{
                      'app': app.displayName,
                    }),
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: 520,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    strings.leftoverNotice,
                    style:
                        TextStyle(fontSize: 11.5, color: tokens.textSecondary),
                  ),
                  const SizedBox(height: 10),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: <Widget>[
                        for (final LeftoverItem item in items)
                          CheckboxListTile(
                            value: selected.contains(item.path),
                            onChanged: (bool? value) => setState(() {
                              if (value == true) {
                                selected.add(item.path);
                              } else {
                                selected.remove(item.path);
                              }
                            }),
                            dense: true,
                            controlAffinity: ListTileControlAffinity.leading,
                            title: Text(
                              item.path,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.mono(context, fontSize: 10.5),
                            ),
                            subtitle: Text(
                              _label(item, strings),
                              style: TextStyle(
                                fontSize: 10,
                                color: tokens.textSecondary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(strings.keepEverything),
              ),
              FilledButton(
                onPressed: selected.isEmpty
                    ? null
                    : () => Navigator.of(dialogContext).pop(
                          items
                              .where(
                                  (LeftoverItem i) => selected.contains(i.path))
                              .toList(),
                        ),
                child: Text(
                  fillTemplate(strings.deleteSelected, <String, String>{
                    'n': '${selected.length}',
                  }),
                ),
              ),
            ],
          );
        },
      );
    },
  );
}

/// The service records two English labels; the row shows the chosen language
/// for those two and the recorded label for everything else.
String _label(LeftoverItem item, AppsStrings strings) {
  if (item.label == englishAppsStrings.installFolder) {
    return strings.installFolder;
  }
  if (item.label == englishAppsStrings.uninstallEntry) {
    return strings.uninstallEntry;
  }
  return item.label;
}
