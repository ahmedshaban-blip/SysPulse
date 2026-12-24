import 'package:equatable/equatable.dart';

/// One app that went heavy, with the cost it reached and when.
class HeavyEvent extends Equatable {
  const HeavyEvent({
    required this.executableName,
    required this.cpuPercent,
    required this.memoryMb,
    required this.at,
  });

  final String executableName;
  final int cpuPercent;
  final int memoryMb;
  final DateTime at;

  @override
  List<Object?> get props => <Object?>[
        executableName,
        cpuPercent,
        memoryMb,
        at,
      ];
}
