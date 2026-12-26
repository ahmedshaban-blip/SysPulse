import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/core/theme/quvlox_tokens.dart';
import 'package:syspulse/features/settings/domain/entities/app_language.dart';
import 'package:syspulse/features/settings/domain/entities/widget_metric.dart';
import 'package:syspulse/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:syspulse/features/settings/presentation/pages/settings_page.dart';

import 'fake_settings_dependencies.dart';

/// The rest of the settings screen: numbers, the three choices and the buttons.
/// Each one is operated, then its effect is asserted and reloaded.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    prefs = await SharedPreferences.getInstance();
  });

  Future<SettingsCubit> pump(WidgetTester tester, {SettingsCubit? cubit}) async {
    final SettingsCubit settings = cubit ?? await openSettings(prefs: prefs);
    addTearDown(settings.close);
    await tester.pumpWidget(
      BlocProvider<SettingsCubit>.value(
        value: settings,
        child: MaterialApp(
          theme: ThemeData(extensions: const <ThemeExtension<dynamic>>[
            QuvloxTokens.dark,
          ]),
          home: const SettingsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return settings;
  }

  Future<void> typeInto(
    WidgetTester tester,
    int index,
    String value,
  ) async {
    final Finder field = find.byType(TextField).at(index);
    await tester.enterText(field, value);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
  }

  testWidgets('the refresh interval box writes what it was given',
      (WidgetTester tester) async {
    final SettingsCubit settings = await pump(tester);
    await openSection(tester, 'Monitoring');

    await typeInto(tester, 0, '7');

    expect(settings.state.monitoring.refreshSeconds, 7);
    expect((await openSettings(prefs: prefs)).state.monitoring.refreshSeconds, 7);
  });

  testWidgets('the CPU box clamps and stores the clamped value',
      (WidgetTester tester) async {
    final SettingsCubit settings = await pump(tester);
    await openSection(tester, 'Monitoring');

    await typeInto(tester, 1, '400');

    expect(settings.state.monitoring.heavyCpuPercent, 100);
    expect(
      (await openSettings(prefs: prefs)).state.monitoring.heavyCpuPercent,
      100,
    );
  });

  testWidgets('the memory box clamps and stores the clamped value',
      (WidgetTester tester) async {
    final SettingsCubit settings = await pump(tester);
    await openSection(tester, 'Monitoring');

    await typeInto(tester, 2, '3');

    expect(settings.state.monitoring.heavyMemoryMb, 64);
    expect(
      (await openSettings(prefs: prefs)).state.monitoring.heavyMemoryMb,
      64,
    );
  });

  testWidgets('the retention box writes what it was given',
      (WidgetTester tester) async {
    final SettingsCubit settings = await pump(tester);
    await openSection(tester, 'Data');

    await typeInto(tester, 0, '45');

    expect(settings.state.data.logRetentionDays, 45);
    expect(
      (await openSettings(prefs: prefs)).state.data.logRetentionDays,
      45,
    );
  });

  testWidgets('the widget-shows choice changes the metric', (tester) async {
    final SettingsCubit settings = await pump(tester);
    await openSection(tester, 'Monitoring');

    await tester.tap(find.text('CPU and memory'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Memory').last);
    await tester.pumpAndSettle();

    expect(settings.state.monitoring.widgetMetric, WidgetMetric.memory);
    expect(
      (await openSettings(prefs: prefs)).state.monitoring.widgetMetric,
      WidgetMetric.memory,
    );
  });

  testWidgets('the theme choice changes the mode and the shared key',
      (tester) async {
    final SettingsCubit settings = await pump(tester);
    await openSection(tester, 'General');

    await tester.tap(find.text('Dark').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Light').last);
    await tester.pumpAndSettle();

    expect(settings.state.general.themeMode, ThemeMode.light);
    expect(prefs.getBool('syspulse_dark_mode'), isFalse);
  });

  testWidgets('the language choice changes the language and persists it',
      (tester) async {
    final SettingsCubit settings = await pump(tester);
    await openSection(tester, 'General');

    await tester.tap(find.text('English').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arabic').last);
    await tester.pumpAndSettle();

    expect(settings.state.general.language, AppLanguage.arabic);
    expect(
      (await openSettings(prefs: prefs)).state.general.language,
      AppLanguage.arabic,
    );
  });

  testWidgets('a protected process can be added and removed again',
      (tester) async {
    final SettingsCubit settings = await pump(tester);
    await openSection(tester, 'Safety');

    await settings.addProtectedProcess('brave');
    await tester.pumpAndSettle();
    expect(find.text('brave.exe'), findsWidgets);

    await tester.tap(find.byTooltip('Remove'));
    await tester.pumpAndSettle();

    expect(settings.state.safety.protectedProcesses, isEmpty);
    expect(
      (await openSettings(prefs: prefs)).state.safety.protectedProcesses,
      isEmpty,
    );
  });

  testWidgets('an exception can be added and removed again', (tester) async {
    final SettingsCubit settings = await pump(tester);
    await openSection(tester, 'Safety');

    await settings.addException('game');
    await tester.pumpAndSettle();
    expect(settings.state.safety.exceptions, <String>['game.exe']);

    await tester.tap(find.byTooltip('Remove').last);
    await tester.pumpAndSettle();

    expect(settings.state.safety.exceptions, isEmpty);
  });

  testWidgets('Clear log reaches the archive and says so', (tester) async {
    final FakeLogArchive logs = FakeLogArchive();
    final SettingsCubit settings =
        await pump(tester, cubit: await openSettings(prefs: prefs, logs: logs));
    await openSection(tester, 'Data');

    await tester.tap(find.text('Clear log'));
    await tester.pumpAndSettle();

    expect(logs.cleared, 1);
    expect(settings.state.statusMessage, contains('cleared'));
  });

  testWidgets('Export log reaches the archive and shows the path',
      (tester) async {
    final FakeLogArchive logs = FakeLogArchive();
    await pump(tester, cubit: await openSettings(prefs: prefs, logs: logs));
    await openSection(tester, 'Data');

    await tester.tap(find.text('Export log'));
    await tester.pumpAndSettle();

    expect(logs.exported, 1);
    // Twice: the line that says it exported, and the path row that offers to
    // copy it or open its folder.
    expect(find.textContaining(logs.exportPath), findsWidgets);
    expect(find.byTooltip('Copy path'), findsOneWidget);
    expect(find.byTooltip('Show in folder'), findsOneWidget);
  });

  testWidgets('Export settings shows a document that Import can apply',
      (tester) async {
    final SettingsCubit settings = await pump(tester);
    await openSection(tester, 'Data');
    await settings.setRefreshSeconds(11);

    await tester.tap(find.text('Export settings'));
    await tester.pumpAndSettle();
    expect(find.textContaining('"refreshSeconds": 11'), findsOneWidget);

    final String document = settings.state.exportedDocument!;
    await settings.setRefreshSeconds(33);
    await settings.importSettings(document);
    await tester.pumpAndSettle();

    expect(settings.state.monitoring.refreshSeconds, 11);
    expect(
      (await openSettings(prefs: prefs)).state.monitoring.refreshSeconds,
      11,
    );
  });
}
