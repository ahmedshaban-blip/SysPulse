import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/core/ipc/multi_window_ipc_service.dart';
import 'package:syspulse/core/theme/quvlox_tokens.dart';
import 'package:syspulse/features/overlay_widget/presentation/cubit/overlay_cubit.dart';
import 'package:syspulse/features/overlay_widget/presentation/cubit/overlay_state.dart'
    as overlay2;
import 'package:syspulse/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:syspulse/features/settings/presentation/pages/settings_view.dart';

import 'fake_settings_dependencies.dart';

/// Settings is a surface of the dashboard shell, not a screen on top of it: the
/// sidebar and the title bar stay, so there is no trap and no back button to
/// hunt for. Escape returns to the surface the user came from.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  Future<OverlayCubit> openShell(WidgetTester tester) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final OverlayCubit overlay =
        OverlayCubit(prefs: prefs, ipcService: MultiWindowIpcService());
    final SettingsCubit settings = await openSettings(prefs: prefs);
    addTearDown(overlay.close);
    addTearDown(settings.close);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: <BlocProvider<dynamic>>[
          BlocProvider<OverlayCubit>.value(value: overlay),
          BlocProvider<SettingsCubit>.value(value: settings),
        ],
        child: MaterialApp(
          theme: ThemeData(
            extensions: const <ThemeExtension<dynamic>>[QuvloxTokens.dark],
          ),
          home: BlocBuilder<OverlayCubit, overlay2.OverlayState>(
            builder: (BuildContext context, overlay2.OverlayState state) {
              return Scaffold(
                body: Row(
                  children: <Widget>[
                    const SizedBox(
                      width: 200,
                      child: Text('sidebar stays here'),
                    ),
                    Expanded(
                      child: state.activeTab == overlay2.DashboardTab.settings
                          ? const SettingsView()
                          : const Text('dashboard is here'),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return overlay;
  }

  test('opening Settings remembers the tab it came from', () async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final OverlayCubit cubit =
        OverlayCubit(prefs: prefs, ipcService: MultiWindowIpcService());
    addTearDown(cubit.close);
    cubit.selectTab(overlay2.DashboardTab.soloMode);
    cubit.openSettings();

    expect(cubit.state.activeTab, overlay2.DashboardTab.settings);
    expect(cubit.state.previousTab, overlay2.DashboardTab.soloMode);

    cubit.closeSettings();
    expect(cubit.state.activeTab, overlay2.DashboardTab.soloMode);
  });

  test('picking another tab while in Settings leaves it', () async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final OverlayCubit cubit =
        OverlayCubit(prefs: prefs, ipcService: MultiWindowIpcService());
    addTearDown(cubit.close);
    cubit.openSettings();
    cubit.selectTab(overlay2.DashboardTab.ramOptimizer);

    expect(cubit.state.activeTab, overlay2.DashboardTab.ramOptimizer);
    expect(cubit.state.previousTab, overlay2.DashboardTab.processMonitor);
  });

  testWidgets('Settings opens inside the shell, with the sidebar still there',
      (WidgetTester tester) async {
    final OverlayCubit overlay = await openShell(tester);
    overlay.openSettings();
    await tester.pumpAndSettle();

    expect(find.text('sidebar stays here'), findsOneWidget);
    expect(find.text('dashboard is here'), findsNothing);
    expect(find.text('General'), findsAtLeastNWidgets(1));
  });

  testWidgets('Escape returns to the dashboard, not to a rebuilt empty page',
      (WidgetTester tester) async {
    final OverlayCubit overlay = await openShell(tester);
    overlay.selectTab(overlay2.DashboardTab.appBlocker);
    overlay.openSettings();
    await tester.pumpAndSettle();
    expect(find.text('dashboard is here'), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(find.text('dashboard is here'), findsOneWidget);
    expect(overlay.state.activeTab, overlay2.DashboardTab.appBlocker,
        reason: 'the surface he came from, not the default one');
  });

  testWidgets('there is no back button to hunt for any more',
      (WidgetTester tester) async {
    final OverlayCubit overlay = await openShell(tester);
    overlay.openSettings();
    await tester.pumpAndSettle();

    expect(find.text('Back to the dashboard'), findsNothing);
    expect(find.text('العودة إلى اللوحة'), findsNothing);
  });
}
