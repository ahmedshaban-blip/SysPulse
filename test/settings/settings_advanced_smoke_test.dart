import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/features/settings/presentation/cubit/settings_cubit.dart';

import 'fake_settings_dependencies.dart';

/// The Advanced section: where the logs are, whether diagnostics are on, and
/// the elevation state, which is read from Windows and never faked.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('the section renders diagnostics and the log path',
      (WidgetTester tester) async {
    await pumpSettings(tester);
    await openSection(tester, 'Advanced');

    expect(find.text('Advanced'), findsWidgets);
    expect(
      find.widgetWithText(SwitchListTile, 'Diagnostics'),
      findsOneWidget,
    );
    expect(find.textContaining(r'SysPulse\logs'), findsWidgets);
  });

  testWidgets('the diagnostics switch goes through the cubit',
      (WidgetTester tester) async {
    final SettingsCubit cubit = await openSettings();
    await pumpSettings(tester, cubit: cubit);
    await openSection(tester, 'Advanced');

    await tester.tap(find.widgetWithText(SwitchListTile, 'Diagnostics'));
    await tester.pumpAndSettle();

    expect(cubit.state.advanced.diagnosticsEnabled, isTrue);
  });

  testWidgets('the elevation row is on screen and says who we are running as',
      (WidgetTester tester) async {
    await pumpSettings(tester);
    await openSection(tester, 'Advanced');

    expect(find.textContaining('Elevation'), findsWidgets);
    final bool statesSomething = find
            .textContaining(RegExp('Administrator|Standard user'))
            .evaluate()
            .isNotEmpty;
    expect(statesSomething, isTrue);
  });

  testWidgets('the log path comes from the cubit, not from a hard-coded string',
      (WidgetTester tester) async {
    final SettingsCubit cubit = SettingsCubit(
      store: await settingsStoreForTests(),
      startup: FakeStartupRegistration(),
      logs: FakeLogArchive(),
      logPath: r'D:\SysPulse\diagnostics',
    );
    addTearDown(cubit.close);
    await cubit.load();
    await pumpSettings(tester, cubit: cubit);
    await openSection(tester, 'Advanced');

    expect(find.textContaining(r'D:\SysPulse\diagnostics'), findsWidgets);
    expect(find.textContaining(r'SysPulse\logs'), findsNothing);
  });
}
