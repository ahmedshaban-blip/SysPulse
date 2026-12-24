import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/l10n_fill.dart';
import '../../../../core/windows/protected_system_whitelist.dart';
import '../../../settings/domain/entities/app_language.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/entities/heavy_app_sample.dart';
import '../../domain/entities/heavy_event.dart';
import '../../domain/entities/heavy_thresholds.dart';
import '../../domain/entities/quiet_hours.dart';
import '../../domain/heavy_app_monitor.dart';
import '../../domain/repositories/heavy_event_log.dart';
import '../../domain/repositories/notification_process_actions.dart';
import '../../domain/repositories/notification_sink.dart';
import '../l10n/notification_strings.dart';
import 'notification_state.dart';

/// The running feature: one toast per crossing, a day's record behind it, one
/// summary a day, and a Kill that is guarded like every other Kill in SysPulse.
class NotificationCubit extends Cubit<NotificationState> {
  NotificationCubit({
    required NotificationSink sink,
    required HeavyEventLog log,
    required NotificationProcessActions actions,
    required HeavyThresholds Function() thresholds,
    required QuietHours Function() quietHours,
    required AppLanguage Function() language,
    required DateTime Function() now,
    TimeOfDay summaryTime = const TimeOfDay(hour: 9, minute: 0),
  })  : _sink = sink,
        _log = log,
        _actions = actions,
        _thresholds = thresholds,
        _quietHours = quietHours,
        _language = language,
        _now = now,
        _summaryTime = summaryTime,
        _monitor = HeavyAppMonitor(thresholds: thresholds()),
        super(const NotificationState());

  final NotificationSink _sink;
  final HeavyEventLog _log;
  final NotificationProcessActions _actions;
  final HeavyThresholds Function() _thresholds;
  final QuietHours Function() _quietHours;
  final AppLanguage Function() _language;
  final DateTime Function() _now;
  final TimeOfDay _summaryTime;
  final HeavyAppMonitor _monitor;

  int _nextId = 1;

  NotificationStrings get _strings => NotificationStrings.of(_language());

  /// A fresh session starts with nothing armed, so an app that is already heavy
  /// gets its word when the feature is turned on.
  void start() {
    _monitor.rearm();
    emit(state.copyWith(isRunning: true, clearStatus: true));
  }

  void stop() => emit(state.copyWith(isRunning: false));

  /// One poll: every heavy sample is recorded, and only a crossing is a toast.
  Future<void> onSamples(List<HeavyAppSample> samples) async {
    if (!state.isRunning) return;
    final DateTime at = _now();
    _monitor.thresholds = _thresholds();
    final List<HeavyEvent> crossings = _monitor.observe(samples, at);
    for (final HeavyAppSample sample in samples) {
      if (!_monitor.thresholds.isHeavy(sample)) continue;
      await _log.append(
        HeavyEvent(
          executableName: sample.executableName,
          cpuPercent: sample.cpuPercent,
          memoryMb: sample.memoryMb,
          at: at,
        ),
      );
    }
    for (final HeavyEvent crossing in crossings) {
      await _showHeavy(crossing, at);
    }
  }

  /// The once-a-day summary, at the fixed local time. A day with nothing heavy
  /// in it is skipped and not marked, so the first heavy app later that day
  /// still gets summarised.
  Future<void> tick() async {
    if (!state.isRunning) return;
    final DateTime now = _now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime? lastDay = await _log.lastSummaryDay();
    if (lastDay != null && _sameDay(lastDay, today)) return;
    if (now.hour * 60 + now.minute <
        _summaryTime.hour * 60 + _summaryTime.minute) {
      return;
    }
    final List<HeavyEvent> events = await _log.eventsOn(today);
    if (events.isEmpty) return;
    if (_quietHours().covers(now)) return;
    final List<HeavyEvent> ordered = events.toList()
      ..sort((HeavyEvent a, HeavyEvent b) {
        final int byCpu = b.cpuPercent.compareTo(a.cpuPercent);
        return byCpu != 0 ? byCpu : b.memoryMb.compareTo(a.memoryMb);
      });
    final String body = ordered
        .map((HeavyEvent event) =>
            fillTemplate(_strings.summaryLine, <String, String>{
              'app': event.executableName,
              'cpu': '${event.cpuPercent}',
              'memory': '${event.memoryMb}',
            }))
        .join('\n');
    final bool shown = await _show(
      AppNotification(
        id: _nextId++,
        kind: AppNotificationKind.dailySummary,
        title: _strings.summaryTitle,
        body: body,
        executableName: '',
      ),
    );
    if (!shown) return;
    await _log.setLastSummaryDay(today);
    emit(state.copyWith(lastSummaryAt: now));
  }

  /// The Kill button on a notification. Protected processes are refused before
  /// anything is touched, and the refusal says why.
  Future<void> killFromNotification(String executableName) async {
    if (!state.isRunning) return;
    final NotificationStrings strings = _strings;
    if (ProtectedSystemWhitelist.isProtected(executableName)) {
      emit(
        state.copyWith(
          statusMessage: fillTemplate(
            strings.protectedApp,
            <String, String>{'app': executableName},
          ),
        ),
      );
      return;
    }
    final KillResult result = await _actions.kill(executableName);
    emit(
      state.copyWith(
        statusMessage: fillTemplate(
          result.killed ? strings.killed : strings.killFailed,
          <String, String>{'app': executableName},
        ),
      ),
    );
  }

  Future<void> _showHeavy(HeavyEvent crossing, DateTime at) async {
    if (_quietHours().covers(at)) return;
    await _show(
      AppNotification(
        id: _nextId++,
        kind: AppNotificationKind.heavyApp,
        title: fillTemplate(
          _strings.heavyTitle,
          <String, String>{'app': crossing.executableName},
        ),
        body: fillTemplate(_strings.heavyBody, <String, String>{
          'cpu': '${crossing.cpuPercent}',
          'memory': '${crossing.memoryMb}',
        }),
        executableName: crossing.executableName,
      ),
    );
  }

  /// A toast host that throws must not take the poller down with it.
  Future<bool> _show(AppNotification notification) async {
    try {
      await _sink.show(notification);
      return true;
    } catch (_) {
      return false;
    }
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
