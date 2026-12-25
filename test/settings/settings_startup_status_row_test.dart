import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/features/settings/presentation/cubit/settings_cubit.dart';

import 'fake_settings_dependencies.dart';

/// The start-with-Windows row reports what Windows will really do at sign-in,
/// and offers the one action that fixes a task pointing at the wrong copy.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('says nothing is registered, and registering fixes it',
      (WidgetTester tester) async {
    final FakeStartupRegistration startup = FakeStartupRegistration();
    final SettingsCubit cubit = await openSettings(startup: startup);
    await pumpSettings(tester, cubit: cubit);
    await openSection(tester, 'General');

    expect(find.textContaining('Not registered'), findsOneWidget);

    await tester.tap(find.text('Register now'));
    await tester.pumpAndSettle();

    expect(startup.writes, 1);
    expect(find.textContaining('Registered:'), findsOneWidget);
    expect(find.text('Register now'), findsNothing);
  });

  testWidgets('a healthy entry shows when it last ran and how it went',
      (WidgetTester tester) async {
    final FakeStartupRegistration startup = FakeStartupRegistration()
      ..enabled = true;
    final SettingsCubit cubit = await openSettings(startup: startup);
    await pumpSettings(tester, cubit: cubit);
    await openSection(tester, 'General');

    expect(find.textContaining('Registered:'), findsOneWidget);
    expect(find.textContaining('Last run:'), findsOneWidget);
  });

  testWidgets('a task pointing at another copy says so and shows the command',
      (WidgetTester tester) async {
    final FakeStartupRegistration startup = FakeStartupRegistration()
      ..stalePath = true;
    final SettingsCubit cubit = await openSettings(startup: startup);
    await pumpSettings(tester, cubit: cubit);
    await openSection(tester, 'General');

    expect(find.textContaining('starts a different copy'), findsOneWidget);
    expect(find.textContaining('It runs:'), findsOneWidget);
    expect(find.text('Register now'), findsOneWidget);
  });

  testWidgets('an entry that starts without administrator rights is flagged',
      (WidgetTester tester) async {
    final FakeStartupRegistration startup = FakeStartupRegistration()
      ..enabled = true
      ..elevated = false;
    final SettingsCubit cubit = await openSettings(startup: startup);
    await pumpSettings(tester, cubit: cubit);
    await openSection(tester, 'General');

    expect(
      find.textContaining('without administrator rights'),
      findsOneWidget,
    );
    expect(find.text('Register now'), findsOneWidget);
  });

  test('repairStartup reports whether Windows now starts this build', () async {
    final FakeStartupRegistration startup = FakeStartupRegistration()
      ..stalePath = true;
    final SettingsCubit cubit = await openSettings(startup: startup);
    addTearDown(cubit.close);

    expect((await cubit.startupStatus()).pointsAtThisBuild, isFalse);
    expect(await cubit.repairStartup(), isTrue);
    expect((await cubit.startupStatus()).pointsAtThisBuild, isTrue);
  });

  test('a refused repair leaves the entry as it was', () async {
    final FakeStartupRegistration startup = FakeStartupRegistration()
      ..stalePath = true
      ..acceptsWrites = false;
    final SettingsCubit cubit = await openSettings(startup: startup);
    addTearDown(cubit.close);

    expect(await cubit.repairStartup(), isFalse);
    expect((await cubit.startupStatus()).pointsAtThisBuild, isFalse);
  });
}
