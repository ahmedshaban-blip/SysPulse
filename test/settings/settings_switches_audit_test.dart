import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/core/theme/quvlox_tokens.dart';
import 'package:syspulse/features/auto_updater/presentation/cubit/update_cubit.dart';
import 'package:syspulse/features/settings/domain/entities/settings_snapshot.dart';
import 'package:syspulse/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:syspulse/features/settings/presentation/pages/settings_page.dart';

import '../auto_updater/fake_update_dependencies.dart';
import 'fake_settings_dependencies.dart';

/// Every switch on the settings screen: tapping it must change the state, write
/// it, and come back after a reload. A switch that only moves on screen is the
/// defect this file exists to catch.
class _SwitchCase {
  const _SwitchCase({
    required this.section,
    required this.label,
    required this.read,
  });

  final String section;
  final String label;
  final bool Function(SettingsSnapshot snapshot) read;
}

final List<_SwitchCase> _switches = <_SwitchCase>[
  _SwitchCase(
    section: 'General',
    label: 'Start minimized to the widget',
    read: (SettingsSnapshot s) => s.general.startMinimized,
  ),
  _SwitchCase(
    section: 'General',
    label: 'Keep a single instance running',
    read: (SettingsSnapshot s) => s.general.singleInstance,
  ),
  _SwitchCase(
    section: 'General',
    label: 'Check for updates',
    read: (SettingsSnapshot s) => s.general.checkForUpdates,
  ),
  _SwitchCase(
    section: 'Safety',
    label: 'Confirm before Kill',
    read: (SettingsSnapshot s) => s.safety.confirmBeforeKill,
  ),
  _SwitchCase(
    section: 'Safety',
    label: 'Confirm before Freeze',
    read: (SettingsSnapshot s) => s.safety.confirmBeforeFreeze,
  ),
  _SwitchCase(
    section: 'Safety',
    label: 'Restore point before cleaning',
    read: (SettingsSnapshot s) => s.safety.restorePointBeforeCleaning,
  ),
  _SwitchCase(
    section: 'Notifications',
    label: 'Alert when a heavy app appears',
    read: (SettingsSnapshot s) => s.notifications.alertOnHeavyApp,
  ),
  _SwitchCase(
    section: 'Notifications',
    label: 'Daily summary',
    read: (SettingsSnapshot s) => s.notifications.dailySummary,
  ),
  _SwitchCase(
    section: 'Notifications',
    label: 'Quiet hours',
    read: (SettingsSnapshot s) => s.notifications.quietHoursEnabled,
  ),
  _SwitchCase(
    section: 'Advanced',
    label: 'Diagnostics',
    read: (SettingsSnapshot s) => s.advanced.diagnosticsEnabled,
  ),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  for (final _SwitchCase control in _switches) {
    testWidgets('${control.section}: "${control.label}" changes and persists',
        (WidgetTester tester) async {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final SettingsCubit settings = await openSettings(prefs: prefs);
      final UpdateCubit update = UpdateCubit(
        releases: FakeReleaseRepository(),
        preferences: FakeUpdatePreferencesStore(),
        launcher: FakeUpdateLauncher(),
        currentVersion: '1.4.0+8',
        now: () => DateTime(2026, 12, 24),
      );
      addTearDown(settings.close);
      addTearDown(update.close);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: <BlocProvider<dynamic>>[
            BlocProvider<SettingsCubit>.value(value: settings),
            BlocProvider<UpdateCubit>.value(value: update),
          ],
          child: MaterialApp(
            theme: ThemeData(extensions: const <ThemeExtension<dynamic>>[
              QuvloxTokens.dark,
            ]),
            home: const SettingsPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await openSection(tester, control.section);

      final bool before = control.read(settings.state.snapshot);
      await tester.tap(find.widgetWithText(SwitchListTile, control.label));
      await tester.pumpAndSettle();

      expect(control.read(settings.state.snapshot), !before,
          reason: 'the switch must change the state it claims to own');

      final SettingsCubit reloaded = await openSettings(prefs: prefs);
      addTearDown(reloaded.close);
      expect(control.read(reloaded.state.snapshot), !before,
          reason: 'the change must survive a reload');
    });
  }
}
