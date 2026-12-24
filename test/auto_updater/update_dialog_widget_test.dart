import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/core/theme/quvlox_tokens.dart';
import 'package:syspulse/features/auto_updater/domain/entities/release_info.dart';
import 'package:syspulse/features/auto_updater/presentation/cubit/update_cubit.dart';
import 'package:syspulse/features/auto_updater/presentation/widgets/update_dialog.dart';

import 'fake_update_dependencies.dart';

/// What the dialog itself shows: the two versions, the notes, the three
/// answers, and the Download button only when there is something to open.
void main() {
  Future<UpdateCubit> openWith(
    WidgetTester tester,
    ReleaseInfo release,
  ) async {
    final FakeClock clock = FakeClock(DateTime(2026, 12, 24, 3, 30));
    final FakeReleaseRepository releases =
        FakeReleaseRepository(release: release);
    final UpdateCubit cubit = UpdateCubit(
      releases: releases,
      preferences: FakeUpdatePreferencesStore(),
      launcher: FakeUpdateLauncher(),
      currentVersion: '1.2.0+6',
      now: clock.now,
    );
    addTearDown(cubit.close);
    await cubit.check();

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

  testWidgets('headline names both versions and the notes are on screen',
      (WidgetTester tester) async {
    await openWith(tester, sampleRelease());

    expect(find.text('1.2.0+6'), findsOneWidget);
    expect(find.text('1.3.0'), findsOneWidget);
    expect(find.textContaining('tray popup freezing'), findsOneWidget);
  });

  testWidgets('a release with no notes says so instead of showing a blank box',
      (WidgetTester tester) async {
    await openWith(tester, sampleRelease(notes: ''));

    expect(
      find.text('No release notes were published for this version.'),
      findsOneWidget,
    );
  });

  testWidgets('the dialog offers exactly Download, Later and Skip',
      (WidgetTester tester) async {
    await openWith(tester, sampleRelease());

    expect(find.text('Download'), findsOneWidget);
    expect(find.text('Later'), findsOneWidget);
    expect(find.text('Skip this version'), findsOneWidget);
  });

  testWidgets('Download is disabled when the release published no asset',
      (WidgetTester tester) async {
    await openWith(tester, sampleRelease(downloadUrl: null));

    final FilledButton button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Download'),
    );
    expect(button.onPressed, isNull);
    expect(find.textContaining('no installer attached'), findsOneWidget);
  });

  testWidgets('Download is enabled when the release has an installer',
      (WidgetTester tester) async {
    await openWith(tester, sampleRelease());

    final FilledButton button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Download'),
    );
    expect(button.onPressed, isNotNull);
  });
}
