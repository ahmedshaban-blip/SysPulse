import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/features/notifications/domain/entities/heavy_app_sample.dart';
import 'package:syspulse/features/notifications/domain/entities/heavy_event.dart';
import 'package:syspulse/features/notifications/domain/entities/heavy_thresholds.dart';
import 'package:syspulse/features/notifications/domain/heavy_app_monitor.dart';

import 'fake_notification_dependencies.dart';

/// One notification per crossing, not one per poll. An app that stays heavy is
/// heavy once, and only a real recovery re-arms it.
void main() {
  final DateTime at = DateTime(2026, 12, 24, 10, 0);

  HeavyAppMonitor monitor({int cpu = 25, int memory = 750}) => HeavyAppMonitor(
        thresholds: HeavyThresholds(cpuPercent: cpu, memoryMb: memory),
      );

  test('the first heavy sample is one crossing', () {
    final HeavyAppMonitor m = monitor();

    final List<HeavyEvent> events =
        m.observe(<HeavyAppSample>[sample('brave.exe', cpu: 40)], at);

    expect(events, hasLength(1));
    expect(events.single.executableName, 'brave.exe');
    expect(events.single.cpuPercent, 40);
  });

  test('staying heavy does not notify again', () {
    final HeavyAppMonitor m = monitor();
    m.observe(<HeavyAppSample>[sample('brave.exe', cpu: 40)], at);

    final List<HeavyEvent> again = m.observe(
      <HeavyAppSample>[sample('brave.exe', cpu: 55)],
      at.add(const Duration(seconds: 2)),
    );

    expect(again, isEmpty);
  });

  test('dropping below and crossing again is a second notification', () {
    final HeavyAppMonitor m = monitor();
    m.observe(<HeavyAppSample>[sample('brave.exe', cpu: 40)], at);
    m.observe(<HeavyAppSample>[sample('brave.exe', cpu: 5)], at);

    final List<HeavyEvent> second =
        m.observe(<HeavyAppSample>[sample('brave.exe', cpu: 45)], at);

    expect(second, hasLength(1));
  });

  test('crossing on memory alone counts, and so does CPU alone', () {
    final HeavyAppMonitor m = monitor();

    expect(m.observe(<HeavyAppSample>[sample('a.exe', memory: 900)], at),
        hasLength(1));
    expect(m.observe(<HeavyAppSample>[sample('b.exe', cpu: 30)], at),
        hasLength(1));
  });

  test('a sample under both thresholds is not heavy', () {
    final HeavyAppMonitor m = monitor();

    expect(
      m.observe(<HeavyAppSample>[sample('calm.exe', cpu: 24, memory: 749)], at),
      isEmpty,
    );
  });

  test('the thresholds are the ones the settings hold, read at each poll', () {
    final HeavyAppMonitor m = monitor();
    expect(m.observe(<HeavyAppSample>[sample('brave.exe', cpu: 30)], at),
        hasLength(1));

    // The user raised the CPU threshold in the Monitoring section.
    m.thresholds = const HeavyThresholds(cpuPercent: 60, memoryMb: 750);
    m.observe(<HeavyAppSample>[sample('brave.exe', cpu: 1)], at);

    expect(m.observe(<HeavyAppSample>[sample('brave.exe', cpu: 45)], at),
        isEmpty);
  });

  test('an app that exits and comes back heavy notifies again', () {
    final HeavyAppMonitor m = monitor();
    m.observe(<HeavyAppSample>[sample('brave.exe', cpu: 40)], at);

    m.forget('brave.exe');
    final List<HeavyEvent> back =
        m.observe(<HeavyAppSample>[sample('brave.exe', cpu: 40)], at);

    expect(back, hasLength(1));
  });

  test('five heavy polls in a row are still one crossing', () {
    final HeavyAppMonitor m = monitor();
    int crossings = 0;
    for (int i = 0; i < 5; i++) {
      crossings += m
          .observe(<HeavyAppSample>[sample('brave.exe', cpu: 40)], at)
          .length;
    }

    expect(crossings, 1);
    expect(m.isHeavy('brave.exe'), isTrue);
  });
}
