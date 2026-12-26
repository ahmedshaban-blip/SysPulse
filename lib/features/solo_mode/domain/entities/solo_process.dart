import 'package:equatable/equatable.dart';

/// One running process, as the planner sees it.
class SoloProcess extends Equatable {
  const SoloProcess({
    required this.pid,
    required this.executableName,
    this.parentPid,
    this.hasVisibleWindow = true,
  });

  final int pid;
  final String executableName;
  final int? parentPid;

  /// Whether this process owns a window the user can see. Solo Mode only puts
  /// away apps the user is actually looking at: suspending the windowless
  /// helpers behind the shell, the audio stack and the file system is what made
  /// a machine feel like it had stalled, because other processes wait on them.
  final bool hasVisibleWindow;

  @override
  List<Object?> get props =>
      <Object?>[pid, executableName, parentPid, hasVisibleWindow];
}
