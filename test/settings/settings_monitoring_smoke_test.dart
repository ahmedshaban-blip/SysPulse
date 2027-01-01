import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/features/settings/domain/entities/widget_layer_mode.dart';
import 'package:syspulse/features/settings/domain/entities/widget_metric.dart';
import 'package:syspulse/features/settings/presentation/cubit/settings_cubit.dart';

import 'fake_settings_dependencies.dart';

/// The Monitoring section: the numbers on screen are the numbers in the state,
/// and changing one through the cubit moves the screen.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('the section renders the current interval',
      (WidgetTester tester) async {
    final SettingsCubit cubit = await openSettings();
    await pumpSettings(tester, cubit: cubit);
    await openSection(tester, 'Monitoring');

    expect(find.text('Monitoring'), findsWidgets);
    expect(find.textContaining('2'), findsWidgets);
  });

  testWidgets('a new interval from the cubit reaches the screen',
      (WidgetTester tester) async {
    final SettingsCubit cubit = await openSettings();
    await pumpSettings(tester, cubit: cubit);
    await openSection(tester, 'Monitoring');

    await cubit.setRefreshSeconds(17);
    await tester.pumpAndSettle();

    expect(find.textContaining('17'), findsWidgets);
  });

  testWidgets('the heavy thresholds are shown and follow the cubit',
      (WidgetTester tester) async {
    final SettingsCubit cubit = await openSettings();
    await pumpSettings(tester, cubit: cubit);
    await openSection(tester, 'Monitoring');

    expect(find.textContaining('25'), findsWidgets);
    expect(find.textContaining('750'), findsWidgets);

    await cubit.setHeavyCpuPercent(60);
    await cubit.setHeavyMemoryMb(2048);
    await tester.pumpAndSettle();

    expect(find.textContaining('60'), findsWidgets);
    expect(find.textContaining('2048'), findsWidgets);
  });

  testWidgets('the widget metric choice is one of CPU, memory or both',
      (WidgetTester tester) async {
    final SettingsCubit cubit = await openSettings();
    await pumpSettings(tester, cubit: cubit);
    await openSection(tester, 'Monitoring');

    await cubit.setWidgetMetric(WidgetMetric.cpu);
    await tester.pumpAndSettle();

    expect(cubit.state.monitoring.widgetMetric, WidgetMetric.cpu);
    expect(find.textContaining(RegExp('CPU', caseSensitive: false)),
        findsWidgets);
  });

  testWidgets('an out-of-range number typed into the section is clamped',
      (WidgetTester tester) async {
    final SettingsCubit cubit = await openSettings();
    await pumpSettings(tester, cubit: cubit);
    await openSection(tester, 'Monitoring');

    final Finder field = find.byType(TextField).first;
    await tester.enterText(field, '9999');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(cubit.state.monitoring.refreshSeconds, lessThanOrEqualTo(60));
    expect(cubit.state.monitoring.refreshSeconds, greaterThanOrEqualTo(1));
  });

  testWidgets('the widget layer choice is on the section and follows the cubit',
      (WidgetTester tester) async {
    final SettingsCubit cubit = await openSettings();
    await pumpSettings(tester, cubit: cubit);
    await openSection(tester, 'Monitoring');

    expect(find.text('Widget stays'), findsOneWidget);
    expect(find.text('Above all windows'), findsOneWidget);

    await cubit.setWidgetLayerMode(WidgetLayerMode.desktopOnly);
    await tester.pumpAndSettle();

    expect(find.text('On the desktop only'), findsOneWidget);
    expect(cubit.state.monitoring.widgetLayerMode, WidgetLayerMode.desktopOnly);
  });
}
