part of 'notification_cubit.dart';

/// The notification's own button, split out so the poller stays readable.
extension NotificationCubitActions on NotificationCubit {
  /// The once-a-day summary, at the fixed local time. A day with nothing heavy
  /// in it is skipped and not marked, so the first heavy app later that day
  /// still gets summarised.
  Future<void> tick() async {
    if (!state.isRunning) return;
    final DateTime now = _now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime? lastDay = await _log.lastSummaryDay();
    if (lastDay != null && sameDay(lastDay, today)) return;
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
    emitState(state.copyWith(lastSummaryAt: now));
  }

  /// The Kill button on a notification. Protected processes are refused before
  /// anything is touched, and the refusal says why.
  Future<void> killFromNotification(String executableName) async {
    if (!state.isRunning) return;
    final NotificationStrings strings = _strings;
    if (ProtectedSystemWhitelist.isProtected(executableName)) {
      emitState(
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
    emitState(
      state.copyWith(
        statusMessage: fillTemplate(
          result.killed ? strings.killed : strings.killFailed,
          <String, String>{'app': executableName},
        ),
      ),
    );
  }
}
