import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/features/auto_updater/domain/repositories/update_notifier.dart';
import 'package:syspulse/features/auto_updater/domain/repositories/update_window_presenter.dart';
import 'package:syspulse/features/auto_updater/presentation/cubit/update_cubit.dart';
import 'package:syspulse/features/auto_updater/presentation/widgets/update_check_host.dart';
import 'package:syspulse/features/auto_updater/presentation/widgets/update_dialog.dart';

import 'fake_update_dependencies.dart';

/// The window the dialog needs. Counts the times it was asked to come forward,
/// so a test can tell "shown in a hidden window" apart from "brought to front".
class _RecordingPresenter implements UpdateWindowPresenter {
  int reveals = 0;
  bool throws = false;

  @override
  Future<void> reveal() async {
    reveals++;
    if (throws) throw StateError('no window to show');
  }
}

/// The toast. Records what was said and keeps the click handler, so a test can
/// press the notification the way Windows would.
class _RecordingNotifier implements UpdateNotifier {
  int posts = 0;
  String? title;
  String? body;
  void Function()? onOpen;
  bool throws = false;

  @override
  Future<void> showUpdateReady({
    required String title,
    required String body,
    required void Function() onOpen,
  }) async {
    posts++;
    this.title = title;
    this.body = body;
    this.onOpen = onOpen;
    if (throws) throw StateError('no toast service');
  }
}

void main() {
  late FakeReleaseRepository releases;
  late FakeUpdatePreferencesStore preferences;
  late FakeUpdateLauncher launcher;
  late FakeClock clock;
  late _RecordingPresenter presenter;
  late _RecordingNotifier notifier;

  setUp(() {
    clock = FakeClock(DateTime(2026, 12, 25, 7, 0));
    releases = FakeReleaseRepository(release: sampleRelease(tag: 'v1.5.3'));
    preferences = FakeUpdatePreferencesStore();
    launcher = FakeUpdateLauncher();
    presenter = _RecordingPresenter();
    notifier = _RecordingNotifier();
  });

  Future<UpdateCubit> pumpHost(WidgetTester tester) async {
    final UpdateCubit cubit = buildUpdateCubit(
      releases: releases,
      preferences: preferences,
      launcher: launcher,
      now: clock.now,
      currentVersion: '1.5.2+11',
    );
    addTearDown(cubit.close);
    await tester.pumpWidget(
      BlocProvider<UpdateCubit>.value(
        value: cubit,
        child: MaterialApp(
          home: UpdateCheckHost(
            presenter: presenter,
            notifier: notifier,
            child: const Scaffold(body: Text('dashboard')),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return cubit;
  }

  testWidgets('an update found at launch brings the window forward first',
      (WidgetTester tester) async {
    await pumpHost(tester);

    expect(releases.calls, 1, reason: 'the launch check runs');
    expect(presenter.reveals, 1, reason: 'the window comes forward');
    expect(find.byType(UpdateDialog), findsOneWidget);
  });

  testWidgets('a hidden start still ends with the dialog on screen',
      (WidgetTester tester) async {
    // Starting minimized to the widget is the shipped default: the dashboard
    // is hidden when the check lands, and the dialog must still be reachable.
    final UpdateCubit cubit = await pumpHost(tester);
    expect(find.byType(UpdateDialog), findsOneWidget);
    expect(presenter.reveals, greaterThanOrEqualTo(1));

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    expect(find.byType(UpdateDialog), findsNothing);
    expect(cubit.state.status.name, 'dismissed');
  });

  testWidgets('the toast names the release', (WidgetTester tester) async {
    await pumpHost(tester);

    expect(notifier.posts, 1);
    expect(notifier.body, '1.5.3');
    expect(notifier.title, isNotNull);
  });

  testWidgets('clicking the toast brings the app back with the dialog',
      (WidgetTester tester) async {
    await pumpHost(tester);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.byType(UpdateDialog), findsNothing);

    final int revealsBefore = presenter.reveals;
    notifier.onOpen!();
    await tester.pumpAndSettle();

    expect(presenter.reveals, revealsBefore + 1);
    expect(find.byType(UpdateDialog), findsOneWidget);
  });

  testWidgets('a toast that fails does not cost the dialog',
      (WidgetTester tester) async {
    notifier.throws = true;
    await pumpHost(tester);

    expect(find.byType(UpdateDialog), findsOneWidget);
  });

  testWidgets('a window that refuses to show does not swallow the offer',
      (WidgetTester tester) async {
    presenter.throws = true;
    await pumpHost(tester);

    expect(find.byType(UpdateDialog), findsOneWidget);
  });

  testWidgets('the host starts the hourly check exactly once',
      (WidgetTester tester) async {
    await pumpHost(tester);
    expect(releases.calls, 1);

    // A second host over the same cubit must not add a second timer.
    await tester.pumpWidget(
      BlocProvider<UpdateCubit>.value(
        value: tester.element(find.byType(UpdateCheckHost)).read<UpdateCubit>(),
        child: MaterialApp(
          home: UpdateCheckHost(
            presenter: presenter,
            notifier: notifier,
            child: const Scaffold(body: Text('dashboard again')),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(releases.calls, 1, reason: 'inside the hour, nothing is asked');
  });
}
