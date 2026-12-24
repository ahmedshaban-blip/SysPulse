import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/features/settings/domain/entities/app_language.dart';
import 'package:syspulse/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:syspulse/features/settings/presentation/pages/settings_page.dart';

import 'fake_settings_dependencies.dart';

/// Arabic and English are both real: the choice has to reach the words on
/// screen and the reading direction, and it has to survive a relaunch.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('a stored code maps to a language, and junk maps to English', () {
    expect(AppLanguage.fromCode('ar'), AppLanguage.arabic);
    expect(AppLanguage.fromCode('en'), AppLanguage.english);
    expect(AppLanguage.fromCode(null), AppLanguage.english);
    expect(AppLanguage.fromCode('klingon'), AppLanguage.english);
    expect(AppLanguage.arabic.code, 'ar');
    expect(AppLanguage.english.code, 'en');
  });

  test('choosing Arabic is remembered for the next launch', () async {
    final SettingsCubit first = await openSettings();
    addTearDown(first.close);
    await first.setLanguage(AppLanguage.arabic);

    final SettingsCubit second = await openSettings();
    addTearDown(second.close);
    expect(second.state.general.language, AppLanguage.arabic);
  });

  testWidgets('English shows the English headings', (WidgetTester tester) async {
    await pumpSettings(tester, language: AppLanguage.english);

    for (final String title in sectionTitles) {
      expect(find.text(title), findsWidgets, reason: 'missing "$title"');
    }
    expect(find.textContaining(arabicScript), findsNothing);
  });

  testWidgets('Arabic replaces the headings and reads right to left',
      (WidgetTester tester) async {
    final SettingsCubit cubit = await openSettings();
    addTearDown(cubit.close);
    await cubit.setLanguage(AppLanguage.arabic);

    await pumpSettings(tester, cubit: cubit, language: AppLanguage.arabic);

    expect(find.textContaining(arabicScript), findsWidgets);
    expect(find.text('General'), findsNothing);
    expect(find.text('Safety'), findsNothing);

    final BuildContext context =
        tester.element(find.byType(SettingsPage).first);
    expect(Directionality.of(context), TextDirection.rtl);
  });

  testWidgets('switching back to English restores the English headings',
      (WidgetTester tester) async {
    final SettingsCubit cubit = await openSettings();
    addTearDown(cubit.close);
    await cubit.setLanguage(AppLanguage.arabic);
    await pumpSettings(tester, cubit: cubit, language: AppLanguage.arabic);

    await cubit.setLanguage(AppLanguage.english);
    await pumpSettings(tester, cubit: cubit, language: AppLanguage.english);

    expect(find.text('General'), findsWidgets);
    expect(find.textContaining(arabicScript), findsNothing);
  });
}
