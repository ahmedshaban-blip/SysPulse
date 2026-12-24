import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/features/settings/presentation/cubit/settings_cubit.dart';

import 'fake_settings_dependencies.dart';

/// The General section: it renders, and the start-with-Windows switch tells the
/// truth about the registry instead of remembering a wish.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('the section renders with the start-with-Windows switch',
      (WidgetTester tester) async {
    await pumpSettings(tester);
    await openSection(tester, 'General');

    expect(find.text('General'), findsWidgets);
    expect(
      find.widgetWithText(SwitchListTile, 'Start with Windows'),
      findsOneWidget,
    );
  });

  testWidgets('turning it on goes through the Windows entry',
      (WidgetTester tester) async {
    final FakeStartupRegistration startup = FakeStartupRegistration();
    final SettingsCubit cubit = await openSettings(startup: startup);
    await pumpSettings(tester, cubit: cubit);
    await openSection(tester, 'General');

    await tester.tap(find.widgetWithText(SwitchListTile, 'Start with Windows'));
    await tester.pumpAndSettle();

    expect(startup.writes, 1);
    expect(startup.enabled, isTrue);
    expect(cubit.state.general.launchWithWindows, isTrue);
  });

  testWidgets('a refused registry write leaves the switch off and says so',
      (WidgetTester tester) async {
    final FakeStartupRegistration startup = FakeStartupRegistration()
      ..acceptsWrites = false;
    final SettingsCubit cubit = await openSettings(startup: startup);
    await pumpSettings(tester, cubit: cubit);
    await openSection(tester, 'General');

    await tester.tap(find.widgetWithText(SwitchListTile, 'Start with Windows'));
    await tester.pumpAndSettle();

    expect(cubit.state.general.launchWithWindows, isFalse);
    final SwitchListTile tile =
        tester.widget<SwitchListTile>(
          find.widgetWithText(SwitchListTile, 'Start with Windows'),
        );
    expect(tile.value, isFalse);
    expect(find.textContaining('Windows did not accept'), findsOneWidget);
  });

  testWidgets('the language control lists English and Arabic',
      (WidgetTester tester) async {
    await pumpSettings(tester);
    await openSection(tester, 'General');

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(find.text('Arabic'), findsWidgets);
  });
}
