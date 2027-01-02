import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/core/maintenance/scheduled_maintenance_service.dart';

/// The schedule is pure, so every case is checked without a clock or a disk.
void main() {
  final DateTime now = DateTime(2026, 12, 1, 12);

  group('weekly temp cleanup', () {
    test('never runs while it is switched off', () {
      expect(
        isWeeklyCleanupDue(enabled: false, lastRunAt: null, now: now),
        isFalse,
      );
      expect(
        isWeeklyCleanupDue(
          enabled: false,
          lastRunAt: now.subtract(const Duration(days: 90)),
          now: now,
        ),
        isFalse,
      );
    });

    test('runs on the first launch after it is switched on', () {
      expect(
        isWeeklyCleanupDue(enabled: true, lastRunAt: null, now: now),
        isTrue,
      );
    });

    test('does not run again inside the week', () {
      expect(
        isWeeklyCleanupDue(
          enabled: true,
          lastRunAt: now.subtract(const Duration(days: 6, hours: 23)),
          now: now,
        ),
        isFalse,
      );
    });

    test('runs once a week has passed', () {
      expect(
        isWeeklyCleanupDue(
          enabled: true,
          lastRunAt: now.subtract(const Duration(days: 7)),
          now: now,
        ),
        isTrue,
      );
      expect(
        isWeeklyCleanupDue(
          enabled: true,
          lastRunAt: now.subtract(const Duration(days: 21)),
          now: now,
        ),
        isTrue,
      );
    });
  });

  group('idle RAM trim', () {
    test('never runs while it is switched off', () {
      expect(
        isIdlePurgeDue(
          enabled: false,
          idleFor: const Duration(hours: 2),
          now: now,
        ),
        isFalse,
      );
    });

    test('waits for the machine to be quiet', () {
      expect(
        isIdlePurgeDue(
          enabled: true,
          idleFor: const Duration(minutes: 3),
          now: now,
        ),
        isFalse,
      );
    });

    test('runs after ten quiet minutes', () {
      expect(
        isIdlePurgeDue(
          enabled: true,
          idleFor: const Duration(minutes: 10),
          now: now,
        ),
        isTrue,
      );
    });

    test('the cooldown stops it looping on a long idle night', () {
      expect(
        isIdlePurgeDue(
          enabled: true,
          idleFor: const Duration(hours: 3),
          lastPurgeAt: now.subtract(const Duration(minutes: 5)),
          now: now,
        ),
        isFalse,
      );
      expect(
        isIdlePurgeDue(
          enabled: true,
          idleFor: const Duration(hours: 3),
          lastPurgeAt: now.subtract(const Duration(minutes: 31)),
          now: now,
        ),
        isTrue,
      );
    });
  });

  test('the automatic cleanup is limited to the two temp folders', () {
    expect(
      automaticCleanupTargetIds,
      <String>{'user_temp', 'windows_temp'},
    );
  });
}
