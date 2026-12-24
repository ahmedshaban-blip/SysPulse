import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/features/settings/presentation/cubit/settings_cubit.dart';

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
}
