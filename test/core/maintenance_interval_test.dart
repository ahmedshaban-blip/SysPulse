import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/features/settings/domain/entities/maintenance_interval.dart';

/// The interval arithmetic, checked at the edges that actually bite: the last
/// day of a month, February in a leap year, and the turn of a year.
void main() {
  group('clamping', () {
    test('minutes stay between five and a day', () {
      expect(MaintenanceInterval.clampValue(0, MaintenanceIntervalUnit.minutes),
          5);
      expect(MaintenanceInterval.clampValue(15, MaintenanceIntervalUnit.minutes),
          15);
      expect(
        MaintenanceInterval.clampValue(5000, MaintenanceIntervalUnit.minutes),
        1440,
      );
    });

    test('hours stay between one and a week', () {
      expect(MaintenanceInterval.clampValue(0, MaintenanceIntervalUnit.hours), 1);
      expect(
        MaintenanceInterval.clampValue(500, MaintenanceIntervalUnit.hours),
        168,
      );
    });

    test('days, weeks and months have their own ceilings', () {
      expect(MaintenanceInterval.clampValue(0, MaintenanceIntervalUnit.days), 1);
      expect(
        MaintenanceInterval.clampValue(400, MaintenanceIntervalUnit.days),
        365,
      );
      expect(
        MaintenanceInterval.clampValue(0, MaintenanceIntervalUnit.weeks),
        1,
      );
      expect(
        MaintenanceInterval.clampValue(60, MaintenanceIntervalUnit.weeks),
        52,
      );
      expect(
        MaintenanceInterval.clampValue(0, MaintenanceIntervalUnit.months),
        1,
      );
      expect(
        MaintenanceInterval.clampValue(18, MaintenanceIntervalUnit.months),
        12,
      );
    });

    test('a stored interval is clamped on the way in', () {
      expect(
        const MaintenanceInterval(0, MaintenanceIntervalUnit.minutes).clamped(),
        const MaintenanceInterval(5, MaintenanceIntervalUnit.minutes),
      );
    });
  });

  group('next run', () {
    test('minutes, hours, days and weeks are plain arithmetic', () {
      final DateTime start = DateTime(2026, 12, 1, 10, 30);
      expect(
        const MaintenanceInterval(15, MaintenanceIntervalUnit.minutes)
            .nextDueAt(start),
        DateTime(2026, 12, 1, 10, 45),
      );
      expect(
        const MaintenanceInterval(6, MaintenanceIntervalUnit.hours)
            .nextDueAt(start),
        DateTime(2026, 12, 1, 16, 30),
      );
      expect(
        const MaintenanceInterval(3, MaintenanceIntervalUnit.days)
            .nextDueAt(start),
        DateTime(2026, 12, 4, 10, 30),
      );
      expect(
        MaintenanceInterval.weekly.nextDueAt(start),
        DateTime(2026, 12, 8, 10, 30),
      );
    });

    test('a month from the 31st lands on the last day of a shorter month', () {
      final DateTime jan31 = DateTime(2027, 1, 31, 9);
      expect(MaintenanceInterval.monthly.nextDueAt(jan31),
          DateTime(2027, 2, 28, 9));
      // April has thirty days.
      expect(MaintenanceInterval.monthly.nextDueAt(DateTime(2027, 3, 31, 9)),
          DateTime(2027, 4, 30, 9));
      // May has thirty-one, so the 31st survives.
      expect(MaintenanceInterval.monthly.nextDueAt(DateTime(2027, 5, 31, 9)),
          DateTime(2027, 6, 30, 9));
    });

    test('February in a leap year keeps the 29th', () {
      expect(MaintenanceInterval.monthly.nextDueAt(DateTime(2028, 1, 31, 9)),
          DateTime(2028, 2, 29, 9));
      // And the 29th itself moves on to the 29th of March.
      expect(MaintenanceInterval.monthly.nextDueAt(DateTime(2028, 2, 29, 9)),
          DateTime(2028, 3, 29, 9));
    });

    test('the turn of a year is a month, not a leap backwards', () {
      expect(MaintenanceInterval.monthly.nextDueAt(DateTime(2026, 12, 31, 23)),
          DateTime(2027, 1, 31, 23));
      expect(MaintenanceInterval.monthly.nextDueAt(DateTime(2026, 12, 15, 8)),
          DateTime(2027, 1, 15, 8));
      // Three months from November crosses the year too.
      expect(
        const MaintenanceInterval(3, MaintenanceIntervalUnit.months)
            .nextDueAt(DateTime(2026, 11, 30, 12)),
        DateTime(2027, 2, 28, 12),
      );
    });
  });

  group('storage', () {
    test('an interval survives being written and read', () {
      const MaintenanceInterval interval =
          MaintenanceInterval(7, MaintenanceIntervalUnit.days);
      expect(interval.storageValue, '7:days');
      expect(MaintenanceInterval.tryParse('7:days'), interval);
    });

    test('nonsense reads as null rather than a wrong interval', () {
      expect(MaintenanceInterval.tryParse(null), isNull);
      expect(MaintenanceInterval.tryParse(''), isNull);
      expect(MaintenanceInterval.tryParse('weekly'), isNull);
      expect(MaintenanceInterval.tryParse('7:fortnights'), isNull);
      expect(MaintenanceInterval.tryParse(':days'), isNull);
    });

    test('a parsed value is clamped like a typed one', () {
      expect(MaintenanceInterval.tryParse('0:minutes'),
          const MaintenanceInterval(5, MaintenanceIntervalUnit.minutes));
      expect(MaintenanceInterval.tryParse('999:months'),
          const MaintenanceInterval(12, MaintenanceIntervalUnit.months));
    });

    test('the presets are what the screen offers', () {
      expect(MaintenanceInterval.presets, <MaintenanceInterval>[
        MaintenanceInterval.every15Minutes,
        MaintenanceInterval.every30Minutes,
        MaintenanceInterval.hourly,
        MaintenanceInterval.daily,
        MaintenanceInterval.weekly,
        MaintenanceInterval.monthly,
      ]);
      expect(MaintenanceInterval.weekly.isPreset, isTrue);
      expect(
        const MaintenanceInterval(7, MaintenanceIntervalUnit.days).isPreset,
        isFalse,
      );
    });
  });
}
