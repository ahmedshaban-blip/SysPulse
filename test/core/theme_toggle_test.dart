import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/core/app/syspulse_material_app.dart';
import 'package:syspulse/features/dashboard/presentation/widgets/title_bar_theme_toggle.dart';
import 'package:syspulse/features/settings/presentation/cubit/settings_cubit.dart';

import '../settings/fake_settings_dependencies.dart';

/// The title bar's theme button and the settings screen must be the same
/// control seen from two places, not two controls that can disagree.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  Future<SettingsCubit> pumpShell(WidgetTester tester) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final SettingsCubit settings = await openSettings(prefs: prefs);
    addTearDown(settings.close);
    await tester.pumpWidget(
      BlocProvider<SettingsCubit>.value(
        value: settings,
        child: const SysPulseMaterialApp(
          home: Scaffold(body: Center(child: TitleBarThemeToggle())),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return settings;
  }

  testWidgets('tapping the title-bar toggle really changes the theme',
      (WidgetTester tester) async {
    final SettingsCubit settings = await pumpShell(tester);
    final BuildContext context = tester.element(find.byType(TitleBarThemeToggle));
    expect(Theme.of(context).brightness, Brightness.dark);

    await tester.tap(find.byIcon(Icons.light_mode_outlined));
    await tester.pumpAndSettle();

    expect(settings.state.general.themeMode, ThemeMode.light);
    expect(Theme.of(context).brightness, Brightness.light);
    expect(find.byIcon(Icons.dark_mode_outlined), findsOneWidget);
  });

  testWidgets('the change the button makes is the one that is stored',
      (WidgetTester tester) async {
    await pumpShell(tester);

    await tester.tap(find.byIcon(Icons.light_mode_outlined));
    await tester.pumpAndSettle();

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('syspulse_dark_mode'), isFalse);

    final SettingsCubit relaunched = await openSettings(prefs: prefs);
    addTearDown(relaunched.close);
    expect(relaunched.state.general.themeMode, ThemeMode.light);
  });

  testWidgets('a theme chosen in settings shows in the title-bar button',
      (WidgetTester tester) async {
    final SettingsCubit settings = await pumpShell(tester);
    expect(find.byTooltip('Switch to Light Theme'), findsOneWidget);

    await settings.setThemeMode(ThemeMode.light);
    await tester.pumpAndSettle();

    expect(find.byTooltip('Switch to Dark Theme'), findsOneWidget);
    expect(find.byIcon(Icons.dark_mode_outlined), findsOneWidget);
  });
}
