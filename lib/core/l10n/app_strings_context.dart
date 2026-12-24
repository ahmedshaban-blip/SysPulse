import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/settings/domain/entities/app_language.dart';
import '../../features/settings/presentation/cubit/settings_cubit.dart';
import 'app_strings.dart';

/// The shell's words, following the language the settings screen chose.
///
/// Reading the cubit here means every surface that uses these words rebuilds
/// itself when the language changes, without any screen having to know about
/// the setting.
/// The language the app is set to, or English on a surface pumped without the
/// settings cubit (a widget test, for one).
AppLanguage languageOf(BuildContext context) {
  try {
    return context.watch<SettingsCubit>().state.general.language;
  } catch (_) {
    return AppLanguage.english;
  }
}

extension AppStringsContext on BuildContext {
  AppStrings get appStrings {
    try {
      return AppStrings.of(
        watch<SettingsCubit>().state.general.language,
      );
    } catch (_) {
      // A surface pumped without the settings cubit still gets words.
      return AppStrings.of(AppLanguage.english);
    }
  }
}
