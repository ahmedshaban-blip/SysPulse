import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/features/notifications/domain/entities/app_notification.dart';
import 'package:syspulse/features/notifications/domain/entities/heavy_app_sample.dart';
import 'package:syspulse/features/notifications/domain/entities/quiet_hours.dart';
import 'package:syspulse/features/notifications/presentation/cubit/notification_cubit.dart';

import 'fake_notification_dependencies.dart';

/// One summary a day, at the fixed local time, with the apps that actually cost
/// something. A quiet day gets no summary at all.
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
    clock = DateTime(2026, 12, 24, 8, 59);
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
    return cubit..start();
  }

  List<AppNotification> summaries() => sink.shown
      .where((AppNotification n) => n.kind == AppNotificationKind.dailySummary)
      .toList();

  Future<void> heavy(NotificationCubit cubit, String name,
      {int cpu = 40, int memory = 900}) async {
    await cubit.onSamples(<HeavyAppSample>[
      sample(name, cpu: cpu, memory: memory),
    ]);
  }

  test('nothing is sent before the fixed local time', () async {
    final NotificationCubit cubit = open();
    await heavy(cubit, 'brave.exe');

    await cubit.tick();

    expect(summaries(), isEmpty);
  });

  test('at the fixed time one summary is sent and it is one per day', () async {
    final NotificationCubit cubit = open();
    await heavy(cubit, 'brave.exe');

    clock = DateTime(2026, 12, 24, 9, 0);
    await cubit.tick();
    await cubit.tick();

    expect(summaries(), hasLength(1));
    expect(summaries().single.body, contains('brave.exe'));
  });

  test('the summary lists the heaviest app first with its peak values',
      () async {
    final NotificationCubit cubit = open();
    await heavy(cubit, 'small.exe', cpu: 30, memory: 800);
    await heavy(cubit, 'huge.exe', cpu: 90, memory: 4000);

    clock = DateTime(2026, 12, 24, 9, 0);
    await cubit.tick();

    final String body = summaries().single.body;
    expect(body.indexOf('huge.exe'), lessThan(body.indexOf('small.exe')));
    expect(body, contains('90'));
    expect(body, contains('4000'));
  });

  test('a quiet day is skipped, and the day is not marked as summarised',
      () async {
    final NotificationCubit cubit = open();

    clock = DateTime(2026, 12, 24, 9, 0);
    await cubit.tick();
    expect(summaries(), isEmpty);
    expect(log.summaryDay, isNull);

    // Something heavy happens later the same day: it still gets summarised.
    clock = DateTime(2026, 12, 24, 10, 0);
    await heavy(cubit, 'brave.exe');
    await cubit.tick();

    expect(summaries(), hasLength(1));
    expect(log.summaryDay, DateTime(2026, 12, 24));
  });

  test('the next day brings a new summary', () async {
    final NotificationCubit cubit = open();
    await heavy(cubit, 'brave.exe');
    clock = DateTime(2026, 12, 24, 9, 0);
    await cubit.tick();

    clock = DateTime(2026, 12, 25, 9, 1);
    await heavy(cubit, 'discord.exe');
    await cubit.tick();

    expect(summaries(), hasLength(2));
    expect(summaries().last.body, contains('discord.exe'));
  });

  test('an event silenced by quiet hours is still in the summary', () async {
    settings.quietHours = const QuietHours(
      enabled: true,
      startMinutes: 0,
      endMinutes: 1439,
    );
    final NotificationCubit cubit = open();
    await heavy(cubit, 'brave.exe');
    expect(sink.shown, isEmpty);

    settings.quietHours = const QuietHours();
    clock = DateTime(2026, 12, 24, 9, 0);
    await cubit.tick();

    expect(summaries().single.body, contains('brave.exe'));
  });
}
