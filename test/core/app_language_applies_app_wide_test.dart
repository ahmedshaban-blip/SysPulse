import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/core/app/syspulse_material_app.dart';
import 'package:syspulse/core/l10n/app_strings_context.dart';
import 'package:syspulse/features/dashboard/presentation/widgets/sidebar_nav_tile.dart';
import 'package:syspulse/features/dashboard/presentation/widgets/sidebar_section_label.dart';
import 'package:syspulse/features/settings/domain/entities/app_language.dart';
import 'package:syspulse/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:syspulse/features/settings/presentation/pages/settings_page.dart';
import 'package:syspulse/features/settings/presentation/widgets/settings_back_button.dart';

import '../settings/fake_settings_dependencies.dart';

/// The language belongs to the app, not to the screen that changes it: the
/// dashboard rail has to speak Arabic the moment the setting does, without the
/// app restarting and without the dashboard losing what was on it.
///
/// The rail here is built from the app's own rail widgets; the full
/// SidebarNavigation also needs the process-control cubits, which have no place
/// in a widget test.
class _DashboardHarness extends StatefulWidget {
  const _DashboardHarness();

  @override
  State<_DashboardHarness> createState() => _DashboardHarnessState();
}

class _DashboardHarnessState extends State<_DashboardHarness> {
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: <Widget>[
          const _RailStub(),
          Expanded(
            child: Column(
              children: <Widget>[
                TextField(
                  key: const Key('dashboard-search'),
                  controller: _search,
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (BuildContext routeContext) =>
                          const SettingsPage(),
                    ),
                  ),
                  child: const Text('open settings'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  Future<SettingsCubit> pumpApp(WidgetTester tester) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final SettingsCubit settings = await openSettings(prefs: prefs);
    addTearDown(settings.close);
    await tester.pumpWidget(
      BlocProvider<SettingsCubit>.value(
        value: settings,
        child: const SysPulseMaterialApp(home: _DashboardHarness()),
      ),
    );
    await tester.pumpAndSettle();
    return settings;
  }

  testWidgets('switching language on the settings page changes the dashboard too',
      (WidgetTester tester) async {
    await pumpApp(tester);
    expect(find.text('CORE TELEMETRY'), findsOneWidget);

    await tester.tap(find.text('open settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arabic'));
    await tester.pumpAndSettle();
    // By type, not by its tooltip: the tooltip is translated, so an English
    // finder would only work while the app is still in English.
    await tester.tap(find.byType(SettingsBackButton));
    await tester.pumpAndSettle();

    expect(find.text('CORE TELEMETRY'), findsNothing);
    expect(find.text('القياسات الأساسية'), findsOneWidget);
    expect(find.text('مراقب العمليات'), findsOneWidget);
  });

  testWidgets('the dashboard keeps what was typed on it across the change',
      (WidgetTester tester) async {
    final SettingsCubit settings = await pumpApp(tester);
    await tester.enterText(find.byKey(const Key('dashboard-search')), 'brave');
    await tester.pumpAndSettle();

    await settings.setLanguage(AppLanguage.arabic);
    await tester.pumpAndSettle();

    expect(find.text('brave'), findsOneWidget);
    expect(find.text('القياسات الأساسية'), findsOneWidget);
  });

  testWidgets('a stored language is applied on the next launch',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'syspulse_settings_language_v1': 'ar',
    });

    await pumpApp(tester);

    expect(find.text('القياسات الأساسية'), findsOneWidget);
    final BuildContext context = tester.element(find.text('القياسات الأساسية'));
    expect(Directionality.of(context), TextDirection.rtl);
  });
}

/// The dashboard rail's own two widgets, reading the app-wide strings.
class _RailStub extends StatelessWidget {
  const _RailStub();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 200,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SidebarSectionLabel(label: context.appStrings.sectionCore),
          SidebarNavTile(
            icon: Icons.account_tree_outlined,
            label: context.appStrings.processMonitor,
            isSelected: true,
            onTap: () {},
          ),
        ],
      ),
    );
  }
}
