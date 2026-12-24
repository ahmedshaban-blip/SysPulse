import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/features/notifications/domain/entities/app_notification.dart';
import 'package:syspulse/features/notifications/domain/entities/heavy_app_sample.dart';
import 'package:syspulse/features/notifications/domain/entities/heavy_event.dart';
import 'package:syspulse/features/notifications/domain/entities/quiet_hours.dart';
import 'package:syspulse/features/notifications/presentation/cubit/notification_cubit.dart';

import 'fake_notification_dependencies.dart';

/// The running feature: a toast that names the app and its cost, quiet hours
/// that silence the toast but keep the record, and a Kill that is guarded.
void main() {
  late FakeNotificationSink sink;
  late FakeHeavyEventLog log;
  late FakeProcessActions actions;
  late LiveSettings settings;
  late DateTime clock;

  setUp(() {
    sink = FakeNotificationSink();
    log = FakeHeavyEventLog();
    actions = FakeProcessActions();
    settings = LiveSettings();
    clock = DateTime(2026, 12, 24, 10, 0);
  });

  NotificationCubit open() {
    final NotificationCubit cubit = buildNotifications(
      sink: sink,
      log: log,
      actions: actions,
      settings: settings,
      now: () => clock,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  test('a crossing shows one toast naming the app and its cost', () async {
    final NotificationCubit cubit = open()..start();

    await cubit.onSamples(<HeavyAppSample>[sample('brave.exe', cpu: 40)]);

    expect(sink.shown, hasLength(1));
    final AppNotification toast = sink.shown.single;
    expect(toast.kind, AppNotificationKind.heavyApp);
    expect(toast.executableName, 'brave.exe');
    expect('${toast.title} ${toast.body}', contains('brave.exe'));
    expect('${toast.title} ${toast.body}', contains('40'));
    expect(log.events, hasLength(1));
  });

  test('quiet hours keep the toast away but keep the record', () async {
    settings.quietHours = const QuietHours(
      enabled: true,
      startMinutes: 9 * 60,
      endMinutes: 17 * 60,
    );
    final NotificationCubit cubit = open()..start();

    await cubit.onSamples(<HeavyAppSample>[sample('brave.exe', cpu: 40)]);

    expect(sink.shown, isEmpty);
    expect(log.events, hasLength(1), reason: 'the summary still needs it');
  });

  test('nothing at all happens while the feature is stopped', () async {
    final NotificationCubit cubit = open();

    await cubit.onSamples(<HeavyAppSample>[sample('brave.exe', cpu: 40)]);
    await cubit.tick();

    expect(sink.shown, isEmpty);
    expect(log.events, isEmpty);
  });

  test('starting again after a stop re-arms the app', () async {
    final NotificationCubit cubit = open()..start();
    await cubit.onSamples(<HeavyAppSample>[sample('brave.exe', cpu: 40)]);
    cubit.stop();
    cubit.start();

    await cubit.onSamples(<HeavyAppSample>[sample('brave.exe', cpu: 40)]);

    expect(sink.shown, hasLength(2),
        reason: 'a fresh session is a fresh start, so the second crossing '
            'notifies again');
  });

  test('a protected process is refused from the notification, visibly',
      () async {
    final NotificationCubit cubit = open()..start();

    await cubit.killFromNotification('lsass.exe');

    expect(actions.killed, isEmpty);
    expect(cubit.state.statusMessage, isNotNull);
    expect(cubit.state.statusMessage!.toLowerCase(), contains('protected'));
  });

  test('an ordinary app is killed from the notification', () async {
    final NotificationCubit cubit = open()..start();

    await cubit.killFromNotification('brave.exe');

    expect(actions.killed, <String>['brave.exe']);
    expect(cubit.state.statusMessage, contains('brave.exe'));
  });

  test('a kill Windows refuses is reported instead of looking successful',
      () async {
    actions.failing = true;
    final NotificationCubit cubit = open()..start();

    await cubit.killFromNotification('brave.exe');

    expect(cubit.state.statusMessage!.toLowerCase(), contains('could not'));
  });

  test('a toast host that throws does not take the poller down', () async {
    sink.failing = true;
    final NotificationCubit cubit = open()..start();

    await expectLater(
      cubit.onSamples(<HeavyAppSample>[sample('brave.exe', cpu: 40)]),
      completes,
    );

    expect(log.events, hasLength(1));
  });

  test('the record carries the peak the app actually reached', () async {
    final NotificationCubit cubit = open()..start();

    await cubit.onSamples(<HeavyAppSample>[sample('brave.exe', cpu: 40, memory: 900)]);
    await cubit.onSamples(<HeavyAppSample>[sample('brave.exe', cpu: 70, memory: 1200)]);

    expect(log.events, hasLength(1));
    final HeavyEvent event = log.events.single;
    expect(event.cpuPercent, 70);
    expect(event.memoryMb, 1200);
  });
}
