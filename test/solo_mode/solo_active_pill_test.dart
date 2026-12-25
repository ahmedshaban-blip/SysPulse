import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/core/theme/quvlox_tokens.dart';
import 'package:syspulse/features/solo_mode/domain/entities/solo_mode.dart';
import 'package:syspulse/features/solo_mode/domain/entities/solo_process.dart';
import 'package:syspulse/features/solo_mode/presentation/cubit/solo_mode_cubit.dart';
import 'package:syspulse/features/solo_mode/presentation/widgets/solo_active_pill.dart';

import 'fake_solo_dependencies.dart';

/// The one thing that tells him Solo is running, wherever he is in the app.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  Future<void> pumpPill(WidgetTester tester, SoloModeCubit cubit) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          extensions: const <ThemeExtension<dynamic>>[QuvloxTokens.dark],
        ),
        home: Scaffold(body: SoloActivePill(cubit: cubit)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('nothing is shown while Solo is not running',
      (WidgetTester tester) async {
    final SoloModeCubit cubit =
        await openSolo(FakeSoloController(<SoloProcess>[
      soloProcess(100, 'brave.exe'),
    ]));
    addTearDown(cubit.close);

    await pumpPill(tester, cubit);

    expect(find.text('Solo Mode'), findsNothing);
    expect(find.text('Stop Solo'), findsNothing);
  });

  testWidgets('a running session shows what it is holding',
      (WidgetTester tester) async {
    final FakeSoloController controller = FakeSoloController(<SoloProcess>[
      soloProcess(100, 'brave.exe'),
      soloProcess(102, 'discord.exe'),
    ]);
    final SoloModeCubit cubit = await openSolo(controller);
    addTearDown(cubit.close);
    await cubit.toggleSelection('brave.exe');
    await cubit.start();

    await pumpPill(tester, cubit);

    expect(find.text('Solo Mode'), findsOneWidget);
    expect(find.text('1 frozen · 0 closed'), findsOneWidget);
    expect(find.text('Stop Solo'), findsOneWidget);
  });

  testWidgets('Stop puts everything back in one click',
      (WidgetTester tester) async {
    final FakeSoloController controller = FakeSoloController(<SoloProcess>[
      soloProcess(100, 'brave.exe'),
      soloProcess(102, 'discord.exe'),
    ]);
    final SoloModeCubit cubit = await openSolo(controller);
    addTearDown(cubit.close);
    await cubit.toggleSelection('brave.exe');
    await cubit.start();
    expect(cubit.state.session.mode, SoloMode.freeze);
    expect(controller.frozen, <String>{'discord.exe'});

    await pumpPill(tester, cubit);
    await tester.tap(find.text('Stop Solo'));
    await tester.pumpAndSettle();

    expect(cubit.state.session.isActive, isFalse);
    expect(controller.frozen, isEmpty, reason: 'the frozen app was resumed');
    expect(find.text('Stop Solo'), findsNothing);
  });
}
