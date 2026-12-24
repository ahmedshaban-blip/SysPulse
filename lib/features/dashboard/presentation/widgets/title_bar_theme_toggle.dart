import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/app_strings_context.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../../../settings/presentation/cubit/settings_state.dart';

/// The title bar's theme button.
///
/// It reads and writes the same setting the settings screen owns, so the two
/// cannot disagree and the choice survives a restart.
class TitleBarThemeToggle extends StatelessWidget {
  const TitleBarThemeToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    return BlocBuilder<SettingsCubit, SettingsState>(
      buildWhen: (SettingsState previous, SettingsState current) =>
          previous.general.themeMode != current.general.themeMode,
      builder: (BuildContext context, SettingsState state) {
        final bool isDark = state.general.themeMode == ThemeMode.dark;
        final String tooltip = isDark
            ? context.appStrings.switchToLight
            : context.appStrings.switchToDark;
        return Tooltip(
          message: tooltip,
          child: Material(
            color: tokens.surfaceElevated,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => context.read<SettingsCubit>().setThemeMode(
                    isDark ? ThemeMode.light : ThemeMode.dark,
                  ),
              child: Padding(
                padding: const EdgeInsets.all(7),
                child: Icon(
                  isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                  size: 16,
                  color: tokens.textPrimary,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
