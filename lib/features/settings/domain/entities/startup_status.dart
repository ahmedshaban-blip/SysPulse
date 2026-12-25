import 'package:equatable/equatable.dart';

/// What Windows will really do at sign-in, read from the task itself rather
/// than from the app's own memory of what it wrote.
enum StartupHealth {
  /// No task: nothing starts SysPulse at sign-in.
  missing,

  /// A task exists and runs this build's executable.
  healthy,

  /// A task exists but runs some other copy, so this build never starts.
  stalePath,
}

class StartupStatus extends Equatable {
  const StartupStatus({
    required this.health,
    this.commandLine,
    this.lastRunAt,
    this.lastResult,
  });

  const StartupStatus.missing() : this(health: StartupHealth.missing);

  final StartupHealth health;

  /// The exact command line the task runs, as `schtasks` reports it.
  final String? commandLine;

  /// The task's last run time and result, verbatim from Windows. Both are null
  /// before the task has ever run.
  final String? lastRunAt;
  final String? lastResult;

  bool get isRegistered => health != StartupHealth.missing;

  /// True only when the task runs this build's executable.
  bool get pointsAtThisBuild => health == StartupHealth.healthy;

  @override
  List<Object?> get props =>
      <Object?>[health, commandLine, lastRunAt, lastResult];
}
