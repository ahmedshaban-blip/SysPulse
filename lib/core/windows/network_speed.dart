import 'package:equatable/equatable.dart';

/// What the machine moved over the wire in one sampling window, in bytes per
/// second, both directions.
class NetworkSpeedStats extends Equatable {
  const NetworkSpeedStats({
    this.downloadBytesPerSec = 0,
    this.uploadBytesPerSec = 0,
  });

  final double downloadBytesPerSec;
  final double uploadBytesPerSec;

  bool get isIdle => downloadBytesPerSec <= 0 && uploadBytesPerSec <= 0;

  @override
  List<Object?> get props => <Object?>[downloadBytesPerSec, uploadBytesPerSec];
}

/// The interface counters at one moment. Windows reports them as 32-bit values
/// that wrap, so a difference is taken in the counter's own width.
class NetworkCounters extends Equatable {
  const NetworkCounters({this.received = 0, this.sent = 0});

  final int received;
  final int sent;

  @override
  List<Object?> get props => <Object?>[received, sent];
}

const int _counterMask = 0xFFFFFFFF;

/// How many bytes went through between two readings. A counter that went
/// backwards did not lose traffic: it wrapped, and the difference is taken
/// modulo the counter's width.
int counterDelta(int previous, int current) {
  final int a = previous & _counterMask;
  final int b = current & _counterMask;
  return b >= a ? b - a : (_counterMask + 1) - a + b;
}

/// Turns two readings and the time between them into a rate. Pure, so the
/// arithmetic is testable without a network card.
NetworkSpeedStats speedBetween(
  NetworkCounters? previous,
  NetworkCounters current,
  Duration elapsed,
) {
  final int millis = elapsed.inMilliseconds;
  if (previous == null || millis <= 0) return const NetworkSpeedStats();
  final double seconds = millis / 1000.0;
  return NetworkSpeedStats(
    downloadBytesPerSec: counterDelta(previous.received, current.received) / seconds,
    uploadBytesPerSec: counterDelta(previous.sent, current.sent) / seconds,
  );
}

/// Bytes a second as something a person reads: `0 KB/s`, `420 KB/s`,
/// `2.4 MB/s`.
String formatSpeed(double bytesPerSec) {
  if (bytesPerSec.isNaN || bytesPerSec <= 0) return '0 KB/s';
  const double kb = 1024;
  const double mb = kb * 1024;
  if (bytesPerSec < kb) return '0 KB/s';
  if (bytesPerSec < mb) return '${(bytesPerSec / kb).round()} KB/s';
  return '${(bytesPerSec / mb).toStringAsFixed(1)} MB/s';
}
