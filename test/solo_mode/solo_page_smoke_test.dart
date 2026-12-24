import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/core/theme/quvlox_tokens.dart';
import 'package:syspulse/features/solo_mode/domain/entities/solo_mode.dart';
import 'package:syspulse/features/solo_mode/domain/entities/solo_process.dart';
import 'package:syspulse/features/solo_mode/presentation/cubit/solo_mode_cubit.dart';
import 'package:syspulse/features/solo_mode/presentation/pages/solo_mode_page.dart';

import 'fake_solo_dependencies.dart';

/// The page: the running apps as rows, the mode choice, one Start, and in Close
/// mode a confirmation that names what will go.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  FakeSoloController machine() => FakeSoloController(<SoloProcess>[
        soloProcess(100, 'brave.exe'),
        soloProcess(102, 'discord.exe'),
        soloProcess(106, 'explorer.exe'),
      ]);

  Future<SoloModeCubit> pumpPage(
    WidgetTester tester,
    FakeSoloController controller,
  ) async {
    final SoloModeCubit cubit = await openSolo(controller);
    addTearDown(cubit.close);
    await tester.pumpWidget(
      BlocProvider<SoloModeCubit>.value(
        value: cubit,
        child: MaterialApp(
          theme: ThemeData(
            extensions: const <ThemeExtension<dynamic>>[QuvloxTokens.dark],
          ),
          home: const SoloModePage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return cubit;
  }

  testWidgets('the page lists the running apps and offers both modes',
      (WidgetTester tester) async {
    await pumpPage(tester, machine());

    expect(find.textContaining('Solo Mode'), findsWidgets);
    expect(find.text('brave.exe'), findsWidgets);
    expect(find.text('discord.exe'), findsWidgets);
    expect(find.text('explorer.exe'), findsWidgets);
    expect(find.text('Freeze'), findsWidgets);
    expect(find.text('Close'), findsWidgets);
  });

  testWidgets('tapping a row selects that app through the cubit',
      (WidgetTester tester) async {
    final SoloModeCubit cubit = await pumpPage(tester, machine());

    await tester.tap(find.text('brave.exe').first);
    await tester.pumpAndSettle();

    expect(cubit.state.session.selected, contains('brave.exe'));
  });

  testWidgets('Start in freeze mode freezes the rest and shows the count',
      (WidgetTester tester) async {
    final FakeSoloController controller = machine();
    final SoloModeCubit cubit = await pumpPage(tester, controller);
    await tester.tap(find.text('brave.exe').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();

    expect(controller.frozen, contains('discord.exe'));
    expect(cubit.state.session.isActive, isTrue);
    expect(find.textContaining('frozen'), findsWidgets);
    expect(find.textContaining('Restore'), findsWidgets);
  });

  testWidgets('Close mode asks before it closes anything',
      (WidgetTester tester) async {
    final FakeSoloController controller = machine();
    final SoloModeCubit cubit = await pumpPage(tester, controller);
    await cubit.setMode(SoloMode.close);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();

    expect(controller.closedPids, isEmpty);
    expect(find.textContaining('discord.exe'), findsWidgets);
    expect(find.text('Close them'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
  });

  testWidgets('confirming closes exactly what the dialog named',
      (WidgetTester tester) async {
    final FakeSoloController controller = machine();
    await pumpPage(tester, controller);

    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close them'));
    await tester.pumpAndSettle();

    expect(controller.closedPids, <int>[100, 102]);
    expect(find.textContaining('cannot be undone'), findsWidgets);
  });
}
