import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/core/theme/quvlox_tokens.dart';
import 'package:syspulse/features/auto_updater/presentation/cubit/update_cubit.dart';
import 'package:syspulse/features/auto_updater/presentation/cubit/update_state.dart';
import 'package:syspulse/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:syspulse/features/settings/presentation/pages/settings_page.dart';

import '../auto_updater/fake_update_dependencies.dart';
import '../settings/fake_settings_dependencies.dart';

/// The manual check has to do what the startup check does, ignore the 24-hour
/// gate when asked, and say which of four things happened.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeReleaseRepository releases;
  late FakeUpdatePreferencesStore updatePrefs;
  late FakeUpdateLauncher launcher;
  late FakeClock clock;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    clock = FakeClock(DateTime(2026, 12, 24, 9, 30));
    releases = FakeReleaseRepository();
    updatePrefs = FakeUpdatePreferencesStore();
    launcher = FakeUpdateLauncher();
  });

  UpdateCubit buildUpdate({String currentVersion = '1.4.0+8'}) => UpdateCubit(
        releases: releases,
        preferences: updatePrefs,
        launcher: launcher,
        currentVersion: currentVersion,
        now: clock.now,
      );

  test('a manual check runs even inside the 24-hour window', () async {
    updatePrefs.lastCheck = clock.value.subtract(const Duration(minutes: 5));
    releases.release = sampleRelease(tag: 'v1.5.0', version: '1.5.0');
    final UpdateCubit cubit = buildUpdate();
    addTearDown(cubit.close);

    await cubit.checkNow();

    expect(releases.calls, 1, reason: 'the user asked, so the gate is skipped');
    expect(cubit.state.outcome, UpdateOutcome.available);
  });

  test('a newer release is reported as available with its notes', () async {
    releases.release = sampleRelease(tag: 'v1.5.0', version: '1.5.0');
    final UpdateCubit cubit = buildUpdate();
    addTearDown(cubit.close);

    await cubit.checkNow();

    expect(cubit.state.outcome, UpdateOutcome.available);
    expect(cubit.state.release!.version.toString(), '1.5.0');
    expect(cubit.state.release!.notes, contains('tray popup'));
  });

  test('the same version is reported as up to date, naming it', () async {
    releases.release = sampleRelease(tag: 'v1.4.0', version: '1.4.0');
    final UpdateCubit cubit = buildUpdate();
    addTearDown(cubit.close);

    await cubit.checkNow();

    expect(cubit.state.outcome, UpdateOutcome.upToDate);
    expect(cubit.state.runningVersion, '1.4.0+8');
  });

  test('a failed check reports the failure, not "up to date"', () async {
    releases.release = null;
    final UpdateCubit cubit = buildUpdate();
    addTearDown(cubit.close);

    await cubit.checkNow();

    expect(cubit.state.outcome, UpdateOutcome.failed);
    expect(cubit.state.status, UpdateStatus.idle);
  });

  testWidgets('the button shows checking, then up to date',
      (WidgetTester tester) async {
    releases.release = sampleRelease(tag: 'v1.4.0', version: '1.4.0');
    final UpdateCubit update = buildUpdate();
    final SettingsCubit settings = await openSettings();
    addTearDown(update.close);
    addTearDown(settings.close);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: <BlocProvider<dynamic>>[
          BlocProvider<UpdateCubit>.value(value: update),
          BlocProvider<SettingsCubit>.value(value: settings),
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

    expect(find.text('Check for updates'), findsWidgets);

    await tester.tap(find.text('Check for updates').last);
    await tester.pump();
    await tester.pumpAndSettle();

    expect(update.state.outcome, UpdateOutcome.upToDate);
    expect(find.textContaining('latest version'), findsOneWidget);
    expect(find.textContaining('1.4.0+8'), findsWidgets);
  });

  testWidgets('when an update is available the button offers to install it',
      (WidgetTester tester) async {
    releases.release = sampleRelease(tag: 'v1.5.0', version: '1.5.0');
    final UpdateCubit update = buildUpdate();
    final SettingsCubit settings = await openSettings();
    addTearDown(update.close);
    addTearDown(settings.close);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: <BlocProvider<dynamic>>[
          BlocProvider<UpdateCubit>.value(value: update),
          BlocProvider<SettingsCubit>.value(value: settings),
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

    await update.checkNow();
    await tester.pumpAndSettle();

    expect(find.text('Install 1.5.0'), findsOneWidget);
    expect(find.textContaining('A newer version is available'), findsOneWidget);
  });
}
