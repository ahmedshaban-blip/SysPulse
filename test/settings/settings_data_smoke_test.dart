import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:syspulse/features/settings/presentation/widgets/settings_exported_path.dart';

import 'fake_settings_dependencies.dart';

/// The Data section: retention, and the four buttons that move settings and
/// logs in and out of the app.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('the section renders retention and the four actions',
      (WidgetTester tester) async {
    await pumpSettings(tester);
    await openSection(tester, 'Data');

    expect(find.text('Data'), findsWidgets);
    expect(find.textContaining('30'), findsWidgets);
    expect(find.text('Export log'), findsOneWidget);
    expect(find.text('Clear log'), findsOneWidget);
    expect(find.text('Export settings'), findsOneWidget);
    expect(find.text('Import settings'), findsOneWidget);
  });

  testWidgets('Clear log empties the archive and says it did',
      (WidgetTester tester) async {
    final FakeLogArchive logs = FakeLogArchive();
    final SettingsCubit cubit = await openSettings(logs: logs);
    await pumpSettings(tester, cubit: cubit);
    await openSection(tester, 'Data');

    await tester.tap(find.text('Clear log'));
    await tester.pumpAndSettle();

    expect(logs.cleared, 1);
    expect(cubit.state.statusMessage, isNotNull);
    expect(cubit.state.statusMessage, contains('cleared'));
  });

  testWidgets('Export log reports the file it wrote',
      (WidgetTester tester) async {
    final FakeLogArchive logs = FakeLogArchive();
    final SettingsCubit cubit = await openSettings(logs: logs);
    await pumpSettings(tester, cubit: cubit);
    await openSection(tester, 'Data');

    await tester.tap(find.text('Export log'));
    await tester.pumpAndSettle();

    expect(logs.exported, 1);
    expect(cubit.state.statusMessage, contains(logs.exportPath));
    expect(find.textContaining('syspulse-log-export'), findsWidgets);
  });

  testWidgets('Export settings hands over a document, not a file dialog',
      (WidgetTester tester) async {
    final SettingsCubit cubit = await openSettings();
    await pumpSettings(tester, cubit: cubit);
    await openSection(tester, 'Data');

    await tester.tap(find.text('Export settings'));
    await tester.pumpAndSettle();

    expect(cubit.state.statusMessage, isNotNull);
    expect(find.textContaining('{'), findsWidgets);
  });

  testWidgets('a retention value from the cubit reaches the screen',
      (WidgetTester tester) async {
    final SettingsCubit cubit = await openSettings();
    await pumpSettings(tester, cubit: cubit);
    await openSection(tester, 'Data');

    await cubit.setLogRetentionDays(90);
    await tester.pumpAndSettle();

    expect(find.textContaining('90'), findsWidgets);
  });

  testWidgets('the exported path is on screen with copy and reveal',
      (WidgetTester tester) async {
    final FakeLogArchive logs = FakeLogArchive();
    final SettingsCubit cubit = await openSettings(logs: logs);
    await pumpSettings(tester, cubit: cubit);
    await openSection(tester, 'Data');

    await tester.tap(find.text('Export log'));
    await tester.pumpAndSettle();

    expect(cubit.state.exportedLogPath, logs.exportPath);
    expect(find.textContaining('syspulse-log-export'), findsWidgets);
    expect(find.byTooltip('Copy path'), findsOneWidget);
    expect(find.byTooltip('Show in folder'), findsOneWidget);
  });

  testWidgets('copy puts the whole path on the clipboard',
      (WidgetTester tester) async {
    final FakeLogArchive logs = FakeLogArchive();
    final SettingsCubit cubit = await openSettings(logs: logs);
    await pumpSettings(tester, cubit: cubit);
    await openSection(tester, 'Data');

    await tester.tap(find.text('Export log'));
    await tester.pumpAndSettle();

    final List<MethodCall> calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform,
            (MethodCall call) async {
      calls.add(call);
      return null;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    await tester.tap(find.byTooltip('Copy path'));
    await tester.pumpAndSettle();

    final MethodCall copied = calls.firstWhere(
        (MethodCall call) => call.method == 'Clipboard.setData',
        orElse: () => throw StateError('nothing reached the clipboard'));
    expect((copied.arguments as Map<Object?, Object?>)['text'],
        logs.exportPath);
    expect(cubit.state.statusMessage, contains('Path copied'));
  });

  testWidgets('the row holds the long path on a narrow window without overflow',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final FakeLogArchive logs = FakeLogArchive();
    final SettingsCubit cubit = await openSettings(logs: logs);
    await pumpSettings(tester, cubit: cubit);
    await openSection(tester, 'Data');

    await tester.tap(find.text('Export log'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byTooltip('Copy path'), findsOneWidget);
    final Text shown = tester.widget<Text>(find.descendant(
      of: find.byType(SettingsExportedPath),
      matching: find.textContaining('syspulse-log-export'),
    ));
    expect(shown.maxLines, 1);
    expect(shown.overflow, TextOverflow.ellipsis);
  });

  test('Explorer is asked to open the folder with the file selected', () {
    expect(
      SettingsCubitTransfer.explorerSelectArgs(r'C:\Logs\export.txt'),
      <String>[r'/select,', r'C:\Logs\export.txt'],
    );
  });
}
