import 'package:equatable/equatable.dart';

/// One running process, as the planner sees it.
class SoloProcess extends Equatable {
  const SoloProcess({
    required this.pid,
    required this.executableName,
    this.parentPid,
  });

  final int pid;
  final String executableName;
  final int? parentPid;

  @override
  List<Object?> get props => <Object?>[pid, executableName, parentPid];
}
