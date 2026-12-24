import 'package:equatable/equatable.dart';

import 'heavy_app_sample.dart';

/// What counts as heavy. Either side is enough: a busy app and a bloated app
/// are both worth a word.
class HeavyThresholds extends Equatable {
  const HeavyThresholds({this.cpuPercent = 25, this.memoryMb = 750});

  final int cpuPercent;
  final int memoryMb;

  bool isHeavy(HeavyAppSample sample) =>
      sample.cpuPercent >= cpuPercent || sample.memoryMb >= memoryMb;

  @override
  List<Object?> get props => <Object?>[cpuPercent, memoryMb];
}
