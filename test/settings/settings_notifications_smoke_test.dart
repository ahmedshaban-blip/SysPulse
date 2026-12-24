import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/features/settings/presentation/cubit/settings_cubit.dart';

import 'fake_settings_dependencies.dart';

/// The Notifications section: the heavy-app alert, the daily summary and the
/// quiet window, which only means anything while it is switched on.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('the section renders its three controls',
      (WidgetTester tester) async {
    await pumpSettings(tester);
    await openSection(tester, 'Notifications');

    expect(find.text('Notifications'), findsWidgets);
    expect(find.widgetWithText(SwitchListTile, 'Daily summary'), findsOneWidget);
    expect(find.widgetWithText(SwitchListTile, 'Quiet hours'), findsOneWidget);
  });

  testWidgets('the daily summary goes through the cubit',
      (WidgetTester tester) async {
    final SettingsCubit cubit = await openSettings();
    await pumpSettings(tester, cubit: cubit);
    await openSection(tester, 'Notifications');

    await tester.tap(find.widgetWithText(SwitchListTile, 'Daily summary'));
    await tester.pumpAndSettle();

    expect(cubit.state.notifications.dailySummary, isTrue);
  });

  testWidgets('quiet hours start switched off and turn on from the switch',
      (WidgetTester tester) async {
    final SettingsCubit cubit = await openSettings();
    await pumpSettings(tester, cubit: cubit);
    await openSection(tester, 'Notifications');

    final SwitchListTile before =
        tester.widget<SwitchListTile>(
          find.widgetWithText(SwitchListTile, 'Quiet hours'),
        );
    expect(before.value, isFalse);

    await tester.tap(find.widgetWithText(SwitchListTile, 'Quiet hours'));
    await tester.pumpAndSettle();

    expect(cubit.state.notifications.quietHoursEnabled, isTrue);
  });

  testWidgets('the quiet window on screen follows the cubit',
      (WidgetTester tester) async {
    final SettingsCubit cubit = await openSettings();
    await pumpSettings(tester, cubit: cubit);
    await openSection(tester, 'Notifications');

    expect(find.textContaining('22:00'), findsWidgets);
    expect(find.textContaining('07:00'), findsWidgets);

    await cubit.setQuietHours(
      enabled: true,
      startMinutes: 23 * 60 + 30,
      endMinutes: 6 * 60,
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('23:30'), findsWidgets);
    expect(find.textContaining('06:00'), findsWidgets);
  });

  testWidgets('a quiet window outside the day is clamped, not shown raw',
      (WidgetTester tester) async {
    final SettingsCubit cubit = await openSettings();
    await pumpSettings(tester, cubit: cubit);
    await openSection(tester, 'Notifications');

    await cubit.setQuietHours(enabled: true, startMinutes: 5000, endMinutes: -1);
    await tester.pumpAndSettle();

    expect(cubit.state.notifications.quietHoursStartMinutes, 1439);
    expect(cubit.state.notifications.quietHoursEndMinutes, 0);
    expect(find.textContaining('23:59'), findsWidgets);
    expect(find.textContaining('00:00'), findsWidgets);
  });
}
