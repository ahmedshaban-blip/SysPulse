import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/features/settings/presentation/cubit/settings_cubit.dart';

import 'fake_settings_dependencies.dart';

/// The Safety section: the confirmations, the restore point, and the two lists
/// that decide what SysPulse is not allowed to touch.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('the section renders its confirmations',
      (WidgetTester tester) async {
    await pumpSettings(tester);
    await openSection(tester, 'Safety');

    expect(find.text('Safety'), findsWidgets);
    expect(
      find.widgetWithText(SwitchListTile, 'Confirm before Kill'),
      findsOneWidget,
    );
    expect(
      find.widgetWithText(SwitchListTile, 'Confirm before Freeze'),
      findsOneWidget,
    );
  });

  testWidgets('turning off the Kill confirmation goes through the cubit',
      (WidgetTester tester) async {
    final SettingsCubit cubit = await openSettings();
    await pumpSettings(tester, cubit: cubit);
    await openSection(tester, 'Safety');

    await tester.tap(find.widgetWithText(SwitchListTile, 'Confirm before Kill'));
    await tester.pumpAndSettle();

    expect(cubit.state.safety.confirmBeforeKill, isFalse);
  });

  testWidgets('a process added through the cubit appears in the list',
      (WidgetTester tester) async {
    final SettingsCubit cubit = await openSettings();
    await pumpSettings(tester, cubit: cubit);
    await openSection(tester, 'Safety');

    await cubit.addProtectedProcess('Brave');
    await tester.pumpAndSettle();

    expect(find.textContaining('brave.exe'), findsWidgets);
  });

  testWidgets('a built-in Windows process cannot be added, and the screen says so',
      (WidgetTester tester) async {
    final SettingsCubit cubit = await openSettings();
    await pumpSettings(tester, cubit: cubit);
    await openSection(tester, 'Safety');

    await cubit.addProtectedProcess('svchost');
    await tester.pumpAndSettle();

    expect(cubit.state.safety.protectedProcesses, isEmpty);
    expect(find.textContaining('already protected'), findsOneWidget);
  });

  testWidgets('the restore-point switch is on this section, not the cleaner',
      (WidgetTester tester) async {
    final SettingsCubit cubit = await openSettings();
    await pumpSettings(tester, cubit: cubit);
    await openSection(tester, 'Safety');

    expect(
      find.widgetWithText(SwitchListTile, 'Restore point before cleaning'),
      findsOneWidget,
    );

    await tester.tap(
      find.widgetWithText(SwitchListTile, 'Restore point before cleaning'),
    );
    await tester.pumpAndSettle();

    expect(cubit.state.safety.restorePointBeforeCleaning, isFalse);
  });
}
