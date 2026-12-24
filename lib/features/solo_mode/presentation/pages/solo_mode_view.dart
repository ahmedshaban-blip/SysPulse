import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/l10n/app_strings_context.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../cubit/solo_mode_cubit.dart';
import '../../../settings/domain/entities/app_language.dart';
import '../l10n/solo_mode_strings.dart';
import 'solo_mode_page.dart';

/// The dashboard tab: reads the saved selection once, then hands the page the
/// app-wide cubit so the badge and the page always agree.
class SoloModeView extends StatefulWidget {
  const SoloModeView({super.key});

  @override
  State<SoloModeView> createState() => _SoloModeViewState();
}

class _SoloModeViewState extends State<SoloModeView> {
  late final SoloModeCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = sl<SoloModeCubit>();
    _cubit.setStrings(SoloModeStrings.of(_language()));
    _cubit.load();
  }

  /// The language as the settings screen has it, or English before it loads.
  AppLanguage _language() {
    try {
      return sl<SettingsCubit>().state.general.language;
    } catch (_) {
      return AppLanguage.english;
    }
  }

  @override
  Widget build(BuildContext context) {
    // The words the cubit composes follow the language while the tab is open.
    _cubit.setStrings(SoloModeStrings.of(languageOf(context)));
    return BlocProvider<SoloModeCubit>.value(
      value: _cubit,
      child: const SoloModePage(),
    );
  }
}
