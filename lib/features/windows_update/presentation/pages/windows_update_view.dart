import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/l10n/app_strings_context.dart';
import '../../../settings/domain/entities/app_language.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../cubit/windows_update_cubit.dart';
import '../l10n/windows_update_strings.dart';
import 'windows_update_page.dart';

/// The dashboard tab: reads the saved record once, then hands the page the
/// app-wide cubit.
class WindowsUpdateView extends StatefulWidget {
  const WindowsUpdateView({super.key});

  @override
  State<WindowsUpdateView> createState() => _WindowsUpdateViewState();
}

class _WindowsUpdateViewState extends State<WindowsUpdateView> {
  late final WindowsUpdateCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = sl<WindowsUpdateCubit>();
    _cubit.setStrings(WindowsUpdateStrings.of(_language()));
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
    _cubit.setStrings(WindowsUpdateStrings.of(languageOf(context)));
    return BlocProvider<WindowsUpdateCubit>.value(
      value: _cubit,
      child: const WindowsUpdatePage(),
    );
  }
}
