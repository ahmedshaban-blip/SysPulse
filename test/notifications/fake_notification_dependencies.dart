import 'package:syspulse/features/notifications/domain/entities/app_notification.dart';
import 'package:syspulse/features/notifications/domain/entities/heavy_app_sample.dart';
import 'package:syspulse/features/notifications/domain/entities/heavy_event.dart';
import 'package:syspulse/features/notifications/domain/entities/heavy_thresholds.dart';
import 'package:syspulse/features/notifications/domain/entities/quiet_hours.dart';
import 'package:syspulse/features/notifications/domain/repositories/heavy_event_log.dart';
import 'package:syspulse/features/notifications/domain/repositories/notification_process_actions.dart';
import 'package:syspulse/features/notifications/domain/repositories/notification_sink.dart';
import 'package:syspulse/features/notifications/presentation/cubit/notification_cubit.dart';
import 'package:syspulse/features/settings/domain/entities/app_language.dart';
import 'package:syspulse/features/settings/domain/entities/settings_snapshot.dart';

/// The Windows toast surface, recorded instead of shown.
class FakeNotificationSink implements NotificationSink {
  final List<AppNotification> shown = <AppNotification>[];
  final List<int> cancelled = <int>[];
  bool failing = false;

  @override
  Future<void> show(AppNotification notification) async {
    if (failing) throw StateError('toast host unavailable');
    shown.add(notification);
  }

  @override
  Future<void> cancel(int id) async => cancelled.add(id);
}

/// The heavy-app record. Kept in memory: the point of the tests is what gets
/// recorded and what the summary does with it.
class FakeHeavyEventLog implements HeavyEventLog {
  final List<HeavyEvent> events = <HeavyEvent>[];
  DateTime? summaryDay;

  /// One record per app per day, holding the peak it reached.
  @override
  Future<void> append(HeavyEvent event) async {
    final int index = events.indexWhere((HeavyEvent e) =>
        e.executableName == event.executableName &&
        e.at.year == event.at.year &&
        e.at.month == event.at.month &&
        e.at.day == event.at.day);
    if (index < 0) {
      events.add(event);
      return;
    }
    final HeavyEvent existing = events[index];
    events[index] = HeavyEvent(
      executableName: existing.executableName,
      cpuPercent:
          event.cpuPercent > existing.cpuPercent ? event.cpuPercent : existing.cpuPercent,
      memoryMb:
          event.memoryMb > existing.memoryMb ? event.memoryMb : existing.memoryMb,
      at: existing.at,
    );
  }

  @override
  Future<List<HeavyEvent>> eventsOn(DateTime day) async => events
      .where((HeavyEvent e) =>
          e.at.year == day.year &&
          e.at.month == day.month &&
          e.at.day == day.day)
      .toList();

  @override
  Future<DateTime?> lastSummaryDay() async => summaryDay;

  @override
  Future<void> setLastSummaryDay(DateTime day) async => summaryDay = day;
}

/// The Kill button on the notification, behind the same guard as the dashboard.
class FakeProcessActions implements NotificationProcessActions {
  final List<String> killed = <String>[];
  bool failing = false;

  @override
  Future<KillResult> kill(String executableName) async {
    if (failing) {
      return const KillResult(killed: false, refusalReason: 'access denied');
    }
    killed.add(executableName);
    return const KillResult(killed: true);
  }
}

/// The settings the notification feature reads, so a test can change them the
/// way the Monitoring and Notifications sections would.
class LiveSettings {
  HeavyThresholds thresholds = const HeavyThresholds();
  QuietHours quietHours = const QuietHours();
  AppLanguage language = AppLanguage.english;

  void apply(SettingsSnapshot snapshot) {
    thresholds = HeavyThresholds(
      cpuPercent: snapshot.monitoring.heavyCpuPercent,
      memoryMb: snapshot.monitoring.heavyMemoryMb,
    );
    quietHours = QuietHours(
      enabled: snapshot.notifications.quietHoursEnabled,
      startMinutes: snapshot.notifications.quietHoursStartMinutes,
      endMinutes: snapshot.notifications.quietHoursEndMinutes,
    );
    language = snapshot.general.language;
  }
}

HeavyAppSample sample(
  String executableName, {
  int cpu = 0,
  int memory = 0,
}) =>
    HeavyAppSample(
      executableName: executableName,
      cpuPercent: cpu,
      memoryMb: memory,
    );

/// A cubit wired the way the app wires it, with every outside edge faked.
NotificationCubit buildNotifications({
  required FakeNotificationSink sink,
  required FakeHeavyEventLog log,
  required FakeProcessActions actions,
  required LiveSettings settings,
  required DateTime Function() now,
}) =>
    NotificationCubit(
      sink: sink,
      log: log,
      actions: actions,
      thresholds: () => settings.thresholds,
      quietHours: () => settings.quietHours,
      language: () => settings.language,
      now: now,
    );
