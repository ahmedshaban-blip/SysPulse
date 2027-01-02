import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/core/ipc/multi_window_ipc_service.dart';
import 'package:syspulse/core/theme/quvlox_tokens.dart';
import 'package:syspulse/features/dashboard/presentation/widgets/widget_mode_button.dart';
import 'package:syspulse/features/overlay_widget/presentation/cubit/overlay_cubit.dart';
import 'package:syspulse/features/settings/data/settings_prefs_keys.dart';
import 'package:syspulse/features/settings/domain/entities/widget_layer_mode.dart';
import 'package:syspulse/features/settings/presentation/cubit/settings_cubit.dart';

import '../settings/fake_settings_dependencies.dart';

/// The title bar's widget button: a click while the widget is hidden opens the
/// two places, and a pick writes the one stored value the Settings screen and
/// the tray menu read.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  Future<SettingsCubit> pumpButton(
    WidgetTester tester, {
    SharedPreferences? prefs,
  }) async {
    final SharedPreferences store = prefs ?? await SharedPreferences.getInstance();
    final OverlayCubit overlay =
        OverlayCubit(prefs: store, ipcService: MultiWindowIpcService());
    final SettingsCubit settings = await openSettings(prefs: store);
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
          home: const Scaffold(body: Center(child: WidgetModeButton())),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return settings;
  }

  testWidgets('a click while the widget is hidden opens the two places',
      (WidgetTester tester) async {
    await pumpButton(tester);

    expect(find.text('Above all windows'), findsNothing);

    await tester.tap(find.byType(WidgetModeButton));
    await tester.pumpAndSettle();

    expect(find.text('Widget stays'), findsOneWidget);
    expect(find.text('Above all windows'), findsOneWidget);
    expect(find.text('On the desktop only'), findsOneWidget);
  });

  testWidgets('it opens again on the next click, not only the first',
      (WidgetTester tester) async {
    await pumpButton(tester);

    await tester.tap(find.byType(WidgetModeButton));
    await tester.pumpAndSettle();
    expect(find.text('Above all windows'), findsOneWidget);

    // Dismissed without picking, then asked for again.
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
    expect(find.text('Above all windows'), findsNothing);

    await tester.tap(find.byType(WidgetModeButton));
    await tester.pumpAndSettle();
    expect(find.text('Above all windows'), findsOneWidget);
  });

  testWidgets('a pick writes the same stored value the settings screen owns',
      (WidgetTester tester) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final SettingsCubit settings = await pumpButton(tester, prefs: prefs);

    await tester.tap(find.byType(WidgetModeButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('On the desktop only'));
    await tester.pumpAndSettle();

    expect(settings.state.monitoring.widgetLayerMode,
        WidgetLayerMode.desktopOnly);
    expect(
      prefs.getString(SettingsPrefsKeys.widgetLayerMode),
      WidgetLayerMode.desktopOnly.name,
    );
    // The menu is gone: the pick was the whole interaction.
    expect(find.text('Above all windows'), findsNothing);
  });

  testWidgets('a change made elsewhere is what the menu shows next time',
      (WidgetTester tester) async {
    final SettingsCubit settings = await pumpButton(tester);

    // The settings tile (or the tray) writes it; the button reads the same one.
    await settings.setWidgetLayerMode(WidgetLayerMode.desktopOnly);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(WidgetModeButton));
    await tester.pumpAndSettle();

    final Finder ticked = find.ancestor(
      of: find.byIcon(Icons.check_rounded),
      matching: find.byType(Row),
    );
    expect(
      find.descendant(
        of: ticked.first,
        matching: find.text('On the desktop only'),
      ),
      findsOneWidget,
    );
  });
}
