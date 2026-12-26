import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/quvlox_tokens.dart';
import '../cubit/settings_cubit.dart';
import '../cubit/settings_state.dart';
import '../l10n/settings_strings.dart';
import 'settings_exported_document.dart';
import 'settings_exported_path.dart';
import 'settings_number_field.dart';

/// Data: how long logs are kept, and the four ways settings and logs move in
/// and out of the app.
class SettingsDataSection extends StatelessWidget {
  const SettingsDataSection({
    super.key,
    required this.state,
    required this.strings,
  });

  final SettingsState state;
  final SettingsStrings strings;

  @override
  Widget build(BuildContext context) {
    final SettingsCubit cubit = context.read<SettingsCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SettingsNumberField(
          label: strings.logRetention,
          value: state.data.logRetentionDays,
          suffix: strings.days,
          onSubmitted: cubit.setLogRetentionDays,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            OutlinedButton(
              onPressed: cubit.exportLog,
              child: Text(strings.exportLog),
            ),
            OutlinedButton(
              onPressed: cubit.clearLog,
              child: Text(strings.clearLog),
            ),
            OutlinedButton(
              onPressed: () => _exportSettings(context),
              child: Text(strings.exportSettings),
            ),
            OutlinedButton(
              onPressed: () => showImportSettingsDialog(context, strings),
              child: Text(strings.importSettings),
            ),
          ],
        ),
        if (state.exportedLogPath != null && state.exportedLogPath!.isNotEmpty)
          SettingsExportedPath(
            path: state.exportedLogPath!,
            strings: strings,
          ),
        if (state.exportedDocument != null)
          SettingsExportedDocument(document: state.exportedDocument!),
      ],
    );
  }

  Future<void> _exportSettings(BuildContext context) async {
    final String document =
        await context.read<SettingsCubit>().exportSettings();
    await Clipboard.setData(ClipboardData(text: document));
  }
}

/// Asks for a document to import. Nothing is applied until the text is read and
/// the cubit says it understood it.
Future<void> showImportSettingsDialog(
  BuildContext context,
  SettingsStrings strings,
) async {
  final TextEditingController controller = TextEditingController();
  final SettingsCubit cubit = context.read<SettingsCubit>();
  final QuvloxTokens tokens = context.quvlox;
  await showDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) => AlertDialog(
      title: Text(strings.importSettings),
      content: SizedBox(
        width: 420,
        child: TextField(
          controller: controller,
          maxLines: 8,
          decoration: InputDecoration(
            hintText: strings.pasteDocument,
            border: const OutlineInputBorder(),
            hintStyle: TextStyle(fontSize: 12, color: tokens.textSecondary),
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(strings.remove),
        ),
        FilledButton(
          onPressed: () async {
            final String raw = controller.text;
            Navigator.of(dialogContext).pop();
            await cubit.importSettings(raw);
          },
          child: Text(strings.apply),
        ),
      ],
    ),
  );
  controller.dispose();
}
