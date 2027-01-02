import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/core/windows/network_speed.dart';
import 'package:syspulse/core/windows/win32_network_service.dart';

/// A source that hands out readings in order, so the arithmetic can be checked
/// without a network card.
class _FakeCounters implements NetworkCounterSource {
  _FakeCounters(this.readings);

  final List<NetworkCounters?> readings;
  int _index = 0;

  @override
  NetworkCounters? read() {
    if (_index >= readings.length) return readings.last;
    return readings[_index++];
  }
}

void main() {
  group('counters', () {
    test('a counter that did not wrap is a plain difference', () {
      expect(counterDelta(1000, 1600), 600);
      expect(counterDelta(0, 0), 0);
    });

    test('a counter that wrapped does not lose the traffic', () {
      // 256 bytes to the top, then 256 more after wrapping to zero.
      expect(counterDelta(0xFFFFFF00, 0x100), 512);
      expect(counterDelta(0xFFFFFFFF, 0), 1);
    });

    test('values are read in the counter width', () {
      expect(counterDelta(0x100000000 + 10, 20), 10);
    });
  });

  group('speed', () {
    test('the first reading has nothing to compare against', () {
      expect(
        speedBetween(null, const NetworkCounters(received: 5000), const Duration(seconds: 1)),
        const NetworkSpeedStats(),
      );
    });

    test('no time passing is not a speed', () {
      expect(
        speedBetween(
          const NetworkCounters(received: 100),
          const NetworkCounters(received: 900),
          Duration.zero,
        ),
        const NetworkSpeedStats(),
      );
    });

    test('bytes over the window become bytes a second', () {
      final NetworkSpeedStats stats = speedBetween(
        const NetworkCounters(received: 1000, sent: 500),
        const NetworkCounters(received: 3000, sent: 1500),
        const Duration(milliseconds: 500),
      );
      expect(stats.downloadBytesPerSec, 4000);
      expect(stats.uploadBytesPerSec, 2000);
    });

    test('idle means neither direction moved', () {
      expect(const NetworkSpeedStats().isIdle, isTrue);
      expect(
        const NetworkSpeedStats(downloadBytesPerSec: 1).isIdle,
        isFalse,
      );
    });
  });

  group('formatting', () {
    test('nothing moving reads 0 KB/s', () {
      expect(formatSpeed(0), '0 KB/s');
      expect(formatSpeed(-5), '0 KB/s');
      expect(formatSpeed(double.nan), '0 KB/s');
      expect(formatSpeed(900), '0 KB/s');
    });

    test('kilobytes and megabytes carry their unit', () {
      expect(formatSpeed(1024), '1 KB/s');
      expect(formatSpeed(430080), '420 KB/s');
      expect(formatSpeed(2.5 * 1024 * 1024), '2.5 MB/s');
    });
  });

  group('sampler', () {
    test('the first sample is zero and the second is a rate', () {
      DateTime now = DateTime(2026, 12, 1, 10);
      final NetworkSpeedSampler sampler = NetworkSpeedSampler(
        source: _FakeCounters(<NetworkCounters>[
          const NetworkCounters(received: 0, sent: 0),
          const NetworkCounters(received: 2048, sent: 1024),
        ]),
        now: () => now,
      );

      expect(sampler.sample(), const NetworkSpeedStats());
      now = now.add(const Duration(seconds: 2));
      final NetworkSpeedStats stats = sampler.sample();
      expect(stats.downloadBytesPerSec, 1024);
      expect(stats.uploadBytesPerSec, 512);
    });

    test('a reading that cannot be taken shows nothing and forgets the last', () {
      DateTime now = DateTime(2026, 12, 1, 10);
      final NetworkSpeedSampler sampler = NetworkSpeedSampler(
        source: _FakeCounters(<NetworkCounters?>[
          const NetworkCounters(received: 0),
          null,
          const NetworkCounters(received: 5000),
        ]),
        now: () => now,
      );

      sampler.sample();
      now = now.add(const Duration(seconds: 1));
      expect(sampler.sample(), const NetworkSpeedStats());
      now = now.add(const Duration(seconds: 1));
      expect(sampler.sample(), const NetworkSpeedStats());
    });
  });

  test('the interface row Dart reads is the size Windows writes', () {
    expect(mibIfRowLayoutSize(), mibIfRowBytes);
  });
}
