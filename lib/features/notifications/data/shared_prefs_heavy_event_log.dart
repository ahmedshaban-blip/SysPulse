import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/entities/heavy_event.dart';
import '../domain/repositories/heavy_event_log.dart';

/// The day's record on disk, so a restart does not lose the summary. One entry
/// per app per day, holding the peak it reached.
class SharedPrefsHeavyEventLog implements HeavyEventLog {
  const SharedPrefsHeavyEventLog(this._prefs);

  final SharedPreferences _prefs;

  static const String eventsKey = 'syspulse_notifications_events_v1';
  static const String summaryKey = 'syspulse_notifications_summary_day_v1';

  @override
  Future<void> append(HeavyEvent event) async {
    final List<HeavyEvent> events = _read();
    final int index = events.indexWhere(
      (HeavyEvent e) =>
          _sameDay(e.at, event.at) && e.executableName == event.executableName,
    );
    if (index < 0) {
      events.add(event);
    } else {
      final HeavyEvent existing = events[index];
      events[index] = HeavyEvent(
        executableName: existing.executableName,
        cpuPercent: event.cpuPercent > existing.cpuPercent
            ? event.cpuPercent
            : existing.cpuPercent,
        memoryMb: event.memoryMb > existing.memoryMb
            ? event.memoryMb
            : existing.memoryMb,
        at: existing.at,
      );
    }
    // The summary only needs a few days; a week of peaks is plenty.
    final DateTime cutoff = event.at.subtract(const Duration(days: 7));
    events.removeWhere((HeavyEvent e) => e.at.isBefore(cutoff));
    await _prefs.setString(eventsKey, jsonEncode(_encode(events)));
  }

  @override
  Future<List<HeavyEvent>> eventsOn(DateTime day) async =>
      _read().where((HeavyEvent e) => _sameDay(e.at, day)).toList();

  @override
  Future<DateTime?> lastSummaryDay() async =>
      DateTime.tryParse(_prefs.getString(summaryKey) ?? '');

  @override
  Future<void> setLastSummaryDay(DateTime day) async =>
      _prefs.setString(summaryKey, day.toIso8601String());

  List<HeavyEvent> _read() {
    final String raw = _prefs.getString(eventsKey) ?? '';
    if (raw.isEmpty) return <HeavyEvent>[];
    try {
      final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
      return <HeavyEvent>[
        for (final dynamic entry in decoded)
          HeavyEvent(
            executableName: (entry as Map<String, dynamic>)['app'] as String,
            cpuPercent: entry['cpu'] as int,
            memoryMb: entry['mem'] as int,
            at: DateTime.parse(entry['at'] as String),
          ),
      ];
    } catch (_) {
      return <HeavyEvent>[];
    }
  }

  List<Map<String, Object>> _encode(List<HeavyEvent> events) =>
      <Map<String, Object>>[
        for (final HeavyEvent e in events)
          <String, Object>{
            'app': e.executableName,
            'cpu': e.cpuPercent,
            'mem': e.memoryMb,
            'at': e.at.toIso8601String(),
          },
      ];

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
