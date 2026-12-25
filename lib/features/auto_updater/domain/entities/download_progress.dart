import 'package:equatable/equatable.dart';

/// How far a download has got, in the terms the progress bar shows.
class DownloadProgress extends Equatable {
  const DownloadProgress({
    required this.received,
    required this.total,
    this.bytesPerSecond = 0,
  });

  /// Bytes written so far.
  final int received;

  /// The size the release says the file is, or 0 when it did not say.
  final int total;

  /// A moving estimate of the speed, in bytes per second.
  final double bytesPerSecond;

  /// 0 to 1, and 0 when the total is unknown.
  double get fraction {
    if (total <= 0) return 0;
    final double value = received / total;
    return value < 0 ? 0 : (value > 1 ? 1 : value);
  }

  int get percent => (fraction * 100).round();

  bool get isComplete => total > 0 && received >= total;

  @override
  List<Object?> get props => <Object?>[received, total, bytesPerSecond];
}
