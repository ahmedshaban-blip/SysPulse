import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/features/notifications/domain/entities/app_notification.dart';
import 'package:syspulse/features/notifications/domain/entities/heavy_app_sample.dart';
import 'package:syspulse/features/notifications/presentation/cubit/notification_cubit.dart';
import 'package:syspulse/features/settings/domain/entities/app_language.dart';

import 'fake_notification_dependencies.dart';

/// Notifications are user-visible copy, so they go through the same translation
/// tables as the rest of the app, in both languages.
void main() {
  late FakeNotificationSink sink;
  late FakeHeavyEventLog log;
  late FakeProcessActions actions;
  late LiveSettings settings;

  final RegExp arabic = RegExp('[\u0600-\u06FF]');

  setUp(() {
    sink = FakeNotificationSink();
    log = FakeHeavyEventLog();
    actions = FakeProcessActions();
    settings = LiveSettings();
  });

  NotificationCubit open(DateTime clock) {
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

  Future<AppNotification> toastIn(AppLanguage language, DateTime clock) async {
    settings.language = language;
    final NotificationCubit cubit = open(clock);
    await cubit.onSamples(<HeavyAppSample>[sample('brave.exe', cpu: 40)]);
    return sink.shown.last;
  }

  test('English copy is English', () async {
    final AppNotification toast =
        await toastIn(AppLanguage.english, DateTime(2026, 12, 24, 10));

    expect(toast.title, isNotEmpty);
    expect('${toast.title} ${toast.body}', contains('brave.exe'));
    expect('${toast.title} ${toast.body}', isNot(contains(arabic)));
  });

  test('Arabic copy is actually Arabic', () async {
    final AppNotification toast =
        await toastIn(AppLanguage.arabic, DateTime(2026, 12, 24, 10));

    expect(toast.title, isNotEmpty);
    expect('${toast.title} ${toast.body}', contains(arabic));
  });

  test('the two languages do not produce the same words', () async {
    final AppNotification english =
        await toastIn(AppLanguage.english, DateTime(2026, 12, 24, 10));
    final AppNotification arabicToast =
        await toastIn(AppLanguage.arabic, DateTime(2026, 12, 24, 11));

    expect(english.title, isNot(arabicToast.title));
  });

  test('the app name survives translation, because it is a name', () async {
    final AppNotification toast =
        await toastIn(AppLanguage.arabic, DateTime(2026, 12, 24, 10));

    expect('${toast.title} ${toast.body}', contains('brave.exe'));
  });

  test('the daily summary is translated too', () async {
    settings.language = AppLanguage.arabic;
    final NotificationCubit morning = open(DateTime(2026, 12, 24, 8));
    await morning.onSamples(<HeavyAppSample>[sample('brave.exe', cpu: 40)]);

    final NotificationCubit later = buildNotifications(
      sink: sink,
      log: log,
      actions: actions,
      settings: settings,
      now: () => DateTime(2026, 12, 24, 9, 1),
    );
    addTearDown(later.close);
    later.start();
    await later.tick();

    final AppNotification summary = sink.shown
        .firstWhere((AppNotification n) => n.kind == AppNotificationKind.dailySummary);
    expect(summary.title, contains(arabic));
  });
}
