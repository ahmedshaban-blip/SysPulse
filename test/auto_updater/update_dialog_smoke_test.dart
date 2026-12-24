import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/core/theme/quvlox_tokens.dart';
import 'package:syspulse/features/auto_updater/presentation/cubit/update_cubit.dart';
import 'package:syspulse/features/auto_updater/presentation/cubit/update_state.dart';
import 'package:syspulse/features/auto_updater/presentation/widgets/update_dialog.dart';

import 'fake_update_dependencies.dart';

/// The dialog itself: it renders the version and the notes, and each of the
/// three buttons leaves through the cubit.
void main() {
  late FakeReleaseRepository releases;
  late FakeUpdatePreferencesStore preferences;
  late FakeUpdateLauncher launcher;
  late FakeClock clock;

  setUp(() {
    clock = FakeClock(DateTime(2026, 12, 24, 3, 30));
    releases = FakeReleaseRepository(release: sampleRelease());
    preferences = FakeUpdatePreferencesStore();
    launcher = FakeUpdateLauncher();
  });

  Future<UpdateCubit> pumpDialog(WidgetTester tester) async {
    final UpdateCubit cubit = buildUpdateCubit(
      releases: releases,
      preferences: preferences,
      launcher: launcher,
      now: clock.now,
    );
    addTearDown(cubit.close);
    await cubit.check();
    expect(cubit.state.status, UpdateStatus.updateAvailable);

    await tester.pumpWidget(
      BlocProvider<UpdateCubit>.value(
        value: cubit,
        child: MaterialApp(
          theme: ThemeData(extensions: const <ThemeExtension<dynamic>>[
            QuvloxTokens.dark,
          ]),
          home: Builder(
            builder: (BuildContext context) => Scaffold(
              body: TextButton(
                onPressed: () => showUpdateDialog(context, cubit.state.release!),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return cubit;
  }

  testWidgets('shows the new version, the notes and three answers',
      (WidgetTester tester) async {
    await pumpDialog(tester);

    expect(find.text('A new SysPulse is available'), findsOneWidget);
    expect(find.text('1.3.0'), findsOneWidget);
    expect(find.text('1.2.0+6'), findsOneWidget);
    expect(find.textContaining('tray popup'), findsOneWidget);
    expect(find.text('Download'), findsOneWidget);
    expect(find.text('Later'), findsOneWidget);
    expect(find.text('Skip this version'), findsOneWidget);
  });

  testWidgets('Download opens the asset and closes the dialog',
      (WidgetTester tester) async {
    final UpdateCubit cubit = await pumpDialog(tester);

    await tester.tap(find.text('Download'));
    await tester.pumpAndSettle();

    expect(launcher.opened, hasLength(1));
    expect(cubit.state.status, UpdateStatus.dismissed);
    expect(find.text('A new SysPulse is available'), findsNothing);
  });

  testWidgets('Later snoozes for a week and closes the dialog',
      (WidgetTester tester) async {
    await pumpDialog(tester);

    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();

    expect(preferences.snooze, clock.value.add(const Duration(days: 7)));
    expect(find.text('A new SysPulse is available'), findsNothing);
  });
}
