import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/core/theme/quvlox_tokens.dart';
import 'package:syspulse/features/windows_update/presentation/cubit/windows_update_cubit.dart';
import 'package:syspulse/features/windows_update/presentation/pages/windows_update_page.dart';

import 'fake_update_dependencies.dart';

/// The page has to explain both levels before the user presses anything, and it
/// has to be honest when it cannot act.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Future<WindowsUpdateCubit> pumpPage(
    WidgetTester tester, {
    FakeServiceControl? services,
    bool elevated = true,
  }) async {
    final WindowsUpdateCubit cubit = await openWindowsUpdate(
      services: services ?? FakeServiceControl(),
      elevated: elevated,
      now: () => DateTime(2026, 12, 24, 9),
    );
    addTearDown(cubit.close);
    await tester.pumpWidget(
      BlocProvider<WindowsUpdateCubit>.value(
        value: cubit,
        child: MaterialApp(
          theme: ThemeData(
            extensions: const <ThemeExtension<dynamic>>[QuvloxTokens.dark],
          ),
          home: const WindowsUpdatePage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return cubit;
  }

  testWidgets('the page explains both levels in visible text',
      (WidgetTester tester) async {
    await pumpPage(tester);

    expect(find.textContaining('Windows Update'), findsWidgets);
    // The pause level: Windows' own setting, and nothing else moved.
    expect(find.textContaining('pause setting'), findsWidgets);
    expect(find.textContaining('no service'), findsWidgets);
    // The disable level: what it turns off, and that Restore brings it back.
    expect(find.textContaining('five services'), findsWidgets);
  });

  testWidgets('the active state says updates are running',
      (WidgetTester tester) async {
    await pumpPage(tester);

    expect(find.textContaining('active'), findsWidgets);
    expect(find.text('Pause'), findsWidgets);
    expect(find.text('Disable'), findsWidgets);
    expect(find.text('Restore'), findsWidgets);
  });

  testWidgets('a paused machine shows the date it resumes',
      (WidgetTester tester) async {
    final WindowsUpdateCubit cubit = await pumpPage(tester);

    await cubit.pauseForWeeks(2);
    await tester.pumpAndSettle();

    expect(find.textContaining('paused'), findsWidgets);
    expect(find.textContaining('2027'), findsWidgets);
  });

  testWidgets(
      'a machine with the services off shows the date they were stopped',
      (WidgetTester tester) async {
    final WindowsUpdateCubit cubit = await pumpPage(tester);

    await cubit.disableServices();
    await tester.pumpAndSettle();

    expect(find.textContaining('disabled'), findsWidgets);
    expect(find.textContaining('2026'), findsWidgets);
  });

  testWidgets('without elevation the page says so instead of failing quietly',
      (WidgetTester tester) async {
    await pumpPage(tester, elevated: false);

    expect(find.textContaining('Administrator'), findsWidgets);
  });
}
