import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/auto_updater/presentation/widgets/update_check_host.dart';
import '../../features/dashboard/presentation/pages/main_dashboard_page.dart';
import '../../features/settings/domain/entities/app_language.dart';
import '../../features/settings/presentation/cubit/settings_cubit.dart';
import '../../features/settings/presentation/cubit/settings_state.dart';
import '../theme/app_theme.dart';

/// The MaterialApp shell: theme and language come from the settings screen, and
/// Arabic brings its own direction with Flutter's own localisations.
class SysPulseMaterialApp extends StatelessWidget {
  const SysPulseMaterialApp({
    super.key,
    this.home = const UpdateCheckHost(child: MainDashboardPage()),
  });

  /// The first screen. Overridable so a test can pump the real shell around a
  /// lighter screen instead of the whole dashboard.
  final Widget home;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsCubit, SettingsState>(
      buildWhen: (SettingsState previous, SettingsState current) =>
          previous.general.language != current.general.language ||
          previous.general.themeMode != current.general.themeMode,
      builder: (BuildContext context, SettingsState state) {
        final AppLanguage language = state.general.language;
        return MaterialApp(
          title: 'SysPulse',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: state.general.themeMode,
          locale: Locale(language.code),
          supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: home,
        );
      },
    );
  }
}
