import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/core/app/shutdown_coordinator.dart';
import 'package:syspulse/core/app/shutdown_effects.dart';
import 'package:syspulse/core/theme/quvlox_tokens.dart';
import 'package:syspulse/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:syspulse/features/settings/presentation/pages/settings_page.dart';
import 'package:syspulse/features/settings/presentation/widgets/settings_back_button.dart';

import 'fake_settings_dependencies.dart';

/// Leaving the settings screen must never leave the user stranded, and must
/// never be confused with quitting SysPulse.
class _RecordingEffects implements ShutdownEffects {
  int exits = 0;

  @override
  Future<void> resumeSuspendedProcesses() async {}

  @override
  Future<void> destroyWindows() async {}

  @override
  void exitApplication() => exits++;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _RecordingEffects effects;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    effects = _RecordingEffects();
    GetIt.I.registerSingleton<ShutdownCoordinator>(
      ShutdownCoordinator(effects: effects),
    );
  });

  tearDown(GetIt.I.reset);

  Future<SettingsCubit> openOnDashboard(WidgetTester tester) async {
    final SettingsCubit cubit = await openSettings();
    addTearDown(cubit.close);
    await tester.pumpWidget(
      BlocProvider<SettingsCubit>.value(
        value: cubit,
        child: MaterialApp(
          theme: ThemeData(
            extensions: const <ThemeExtension<dynamic>>[QuvloxTokens.dark],
          ),
          home: const _DashboardStub(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open settings'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    return cubit;
  }

  testWidgets('the back arrow returns to the dashboard and keeps the app alive',
      (WidgetTester tester) async {
    await openOnDashboard(tester);

    await tester.tap(find.byType(SettingsBackButton));
    await tester.pumpAndSettle();

    expect(find.byType(SettingsPage), findsNothing);
    expect(find.text('dashboard is here'), findsOneWidget);
    expect(effects.exits, 0, reason: 'closing a screen is not quitting');
  });

  testWidgets('Escape returns to the dashboard too', (WidgetTester tester) async {
    await openOnDashboard(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(find.byType(SettingsPage), findsNothing);
    expect(find.text('dashboard is here'), findsOneWidget);
    expect(effects.exits, 0);
  });

  testWidgets('the settings screen can be opened again after leaving it',
      (WidgetTester tester) async {
    await openOnDashboard(tester);
    await tester.tap(find.byType(SettingsBackButton));
    await tester.pumpAndSettle();

    await tester.tap(find.text('open settings'));
    await tester.pumpAndSettle();

    expect(find.byType(SettingsPage), findsOneWidget);
    expect(effects.exits, 0);
  });
}

/// Stands in for the dashboard, with the same entry point the title bar has.
class _DashboardStub extends StatelessWidget {
  const _DashboardStub();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: <Widget>[
          const Text('dashboard is here'),
          TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (BuildContext routeContext) => const SettingsPage(),
              ),
            ),
            child: const Text('open settings'),
          ),
        ],
      ),
    );
  }
}
