import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../cubit/settings_cubit.dart';
import '../l10n/settings_strings.dart';

/// The exported log's full path, with the two things a user actually wants to
/// do with it: copy it, or open its folder with the file selected.
///
/// The path is long - `C:\Users\Admin\AppData\Roaming\Quvlox\SysPulse\logs\...`
/// - so it takes the room it can get and truncates in the middle rather than
/// wrapping the sheet into a paragraph.
class SettingsExportedPath extends StatelessWidget {
  const SettingsExportedPath({
    super.key,
    required this.path,
    required this.strings,
  });

  final String path;
  final SettingsStrings strings;

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    final SettingsCubit cubit = context.read<SettingsCubit>();

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: tokens.surfaceSubtle,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tokens.borderSubtle),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.description_outlined, size: 16, color: tokens.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Tooltip(
              message: path,
              child: Text(
                path,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.mono(
                  context,
                  fontSize: 11,
                  color: tokens.textSecondary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: strings.copyPath,
            iconSize: 16,
            visualDensity: VisualDensity.compact,
            onPressed: cubit.copyExportedLogPath,
            icon: Icon(Icons.copy_all_outlined, color: tokens.textSecondary),
          ),
          IconButton(
            tooltip: strings.showInFolder,
            iconSize: 16,
            visualDensity: VisualDensity.compact,
            onPressed: cubit.revealExportedLog,
            icon: Icon(Icons.folder_open_outlined, color: tokens.textSecondary),
          ),
        ],
      ),
    );
  }
}
