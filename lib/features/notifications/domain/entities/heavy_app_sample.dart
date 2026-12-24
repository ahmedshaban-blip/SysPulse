import 'package:equatable/equatable.dart';

/// One app, as one poll saw it.
class HeavyAppSample extends Equatable {
  const HeavyAppSample({
    required this.executableName,
    required this.cpuPercent,
    required this.memoryMb,
  });

  final String executableName;
  final int cpuPercent;
  final int memoryMb;

  @override
  List<Object?> get props => <Object?>[executableName, cpuPercent, memoryMb];
}
