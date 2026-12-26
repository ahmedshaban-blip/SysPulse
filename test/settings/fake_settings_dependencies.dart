import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/core/theme/quvlox_tokens.dart';
import 'package:syspulse/features/settings/domain/entities/app_language.dart';
import 'package:syspulse/features/settings/domain/entities/settings_snapshot.dart';
import 'package:syspulse/features/settings/domain/repositories/log_archive.dart';
import 'package:syspulse/features/settings/data/shared_prefs_settings_store.dart';
import 'package:syspulse/features/settings/domain/repositories/settings_store.dart';
import 'package:syspulse/features/settings/domain/entities/startup_status.dart';
import 'package:syspulse/features/settings/domain/repositories/startup_registration.dart';
import 'package:syspulse/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:syspulse/features/settings/presentation/pages/settings_page.dart';

/// Windows is not here, so the registry write is faked and counted.
class FakeStartupRegistration implements StartupRegistration {
  bool enabled = false;

  /// When false the write is refused, the way a locked-down registry would.
  bool acceptsWrites = true;

  int writes = 0;

  /// A task that exists but runs another copy: the switch is on and nothing
  /// starts, which is the failure that looks like silence.
  bool stalePath = false;

  /// Whether the entry runs with the administrator token it needs.
  bool elevated = true;

  @override
  String? lastFailure;

  @override
  Future<bool> isEnabled() async => enabled;

  @override
  Future<StartupStatus> status() async => StartupStatus(
        health: stalePath
            ? StartupHealth.stalePath
            : (enabled ? StartupHealth.healthy : StartupHealth.missing),
        commandLine: stalePath || enabled
            ? '"C:\\Apps\\SysPulse\\syspulse.exe" --startup'
            : null,
        lastRunAt: enabled && !stalePath ? '12/25/2026 06:00:00' : null,
        lastResult: enabled && !stalePath ? '0' : null,
        highestPrivilege: enabled ? elevated : null,
        startsOnBattery: enabled ? true : null,
      );

  @override
  Future<bool> setEnabled(bool value) async {
    writes++;
    if (!acceptsWrites) return false;
    enabled = value;
    if (value) stalePath = false;
    return true;
  }
}

/// Log files are faked: the suite never touches the user's disk.
class FakeLogArchive implements LogArchive {
  int cleared = 0;
  int exported = 0;
  /// The real shape of the path, long enough that the row has to truncate it.
  String exportPath =
      r'C:\Users\Admin\AppData\Roaming\Quvlox\SysPulse\logs\syspulse-log-export.txt';

  @override
  Future<void> clear() async => cleared++;

  @override
  Future<String> export() async {
    exported++;
    return exportPath;
  }
}

/// A real store over the mock disk, for a test that builds its own cubit.
Future<SettingsStore> settingsStoreForTests() async =>
    SharedPrefsSettingsStore(await SharedPreferences.getInstance());

const String logPathForTests = r'C:\Users\Ahmed\AppData\Roaming\SysPulse\logs';

/// A cubit wired the way the app wires it: a real store over a real
/// (in-memory) SharedPreferences, so every test walks the launch path.
Future<SettingsCubit> openSettings({
  SharedPreferences? prefs,
  FakeStartupRegistration? startup,
  FakeLogArchive? logs,
}) async {
  final SharedPreferences store = prefs ?? await SharedPreferences.getInstance();
  final SettingsCubit cubit = SettingsCubit(
    store: SharedPrefsSettingsStore(store),
    startup: startup ?? FakeStartupRegistration(),
    logs: logs ?? FakeLogArchive(),
    logPath: logPathForTests,
  );
  await cubit.load();
  return cubit;
}

/// Pumps the real settings page the way main.dart does: the cubit above it, the
/// app's theme, and Arabic wired through Flutter's own localisations.
Future<SettingsCubit> pumpSettings(
  WidgetTester tester, {
  SettingsCubit? cubit,
  AppLanguage? language,
}) async {
  final SettingsCubit settings = cubit ?? await openSettings();
  addTearDown(settings.close);
  final AppLanguage shown = language ?? settings.state.general.language;

  await tester.pumpWidget(
    BlocProvider<SettingsCubit>.value(
      value: settings,
      child: MaterialApp(
        theme: ThemeData(
          extensions: const <ThemeExtension<dynamic>>[QuvloxTokens.dark],
        ),
        locale: Locale(shown.code),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
        home: const SettingsPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return settings;
}

/// Brings a section into view, whether the page is one long scroll or a rail
/// of sections: scroll to it if it is not built yet, then tap it.
Future<void> openSection(WidgetTester tester, String title) async {
  final Finder target = find.text(title);
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      target,
      260,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.tap(target.first);
  await tester.pumpAndSettle();
}

/// The six headings the sidebar shows, in English.
const List<String> sectionTitles = <String>[
  'General',
  'Monitoring',
  'Safety',
  'Notifications',
  'Data',
  'Advanced',
];

/// Any Arabic letter: proves the switch changes the words on screen, whatever
/// copy the app ships.
final RegExp arabicScript = RegExp('[\u0600-\u06FF]');

SettingsSnapshot snapshotOf(SettingsCubit cubit) => cubit.state.snapshot;
