import '../entities/heavy_event.dart';

/// The day's record. Every heavy sample goes in, so the summary can name the
/// peak each app reached.
abstract class HeavyEventLog {
  Future<void> append(HeavyEvent event);
  Future<List<HeavyEvent>> eventsOn(DateTime day);
  Future<DateTime?> lastSummaryDay();
  Future<void> setLastSummaryDay(DateTime day);
}
