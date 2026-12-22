import 'package:equatable/equatable.dart';

/// Lifecycle state reported by the service control manager.
enum ServiceRunState {
  running,
  stopped,
  startPending,
  stopPending,
  paused,
  pausedPending,
  continuePending,
  unknown,
}

/// Startup type (dwStartType) reported by the service configuration.
enum ServiceStartType { boot, system, automatic, manual, disabled, unknown }

/// One Windows service, as the Services Manager shows it.
class WindowsService extends Equatable {
  const WindowsService({
    required this.name,
    required this.displayName,
    required this.runState,
    required this.startType,
    required this.delayedAutoStart,
    required this.logonAs,
    required this.processId,
    required this.binaryPath,
    required this.isDriver,
    this.protectionReason,
  });

  /// The internal name, e.g. `wuauserv`. Every action uses this, never the
  /// display name.
  final String name;
  final String displayName;
  final ServiceRunState runState;
  final ServiceStartType startType;
  final bool delayedAutoStart;
  final String logonAs;
  final int processId;
  final String binaryPath;
  final bool isDriver;

  /// Non-null when SysPulse refuses to control this service without Advanced
  /// mode. Holds the short reason shown next to the lock.
  final String? protectionReason;

  bool get isRunning => runState == ServiceRunState.running;

  bool get isPending =>
      runState == ServiceRunState.startPending ||
      runState == ServiceRunState.stopPending ||
      runState == ServiceRunState.pausedPending ||
      runState == ServiceRunState.continuePending;

  bool get isProtected => protectionReason != null;

  bool get canBeControlled => !isDriver;

  bool get isWindowsBinary {
    final String path = binaryPath.toLowerCase();
    return path.contains(r'\windows\system32\') ||
        path.contains(r'\windows\syswow64\') ||
        path.contains(r'\windows\servicing\');
  }

  String get stateLabel => switch (runState) {
        ServiceRunState.running => 'RUNNING',
        ServiceRunState.stopped => 'STOPPED',
        ServiceRunState.startPending => 'STARTING',
        ServiceRunState.stopPending => 'STOPPING',
        ServiceRunState.paused => 'PAUSED',
        ServiceRunState.pausedPending => 'PAUSING',
        ServiceRunState.continuePending => 'RESUMING',
        ServiceRunState.unknown => 'UNKNOWN',
      };

  String get startupLabel => describeStartup(startType, delayedAutoStart);

  /// Shared so the cubit can name the type it is switching to, not the one the
  /// row still shows.
  static String describeStartup(ServiceStartType type, bool delayed) {
    final String base = switch (type) {
      ServiceStartType.boot => 'Boot',
      ServiceStartType.system => 'System',
      ServiceStartType.automatic => 'Automatic',
      ServiceStartType.manual => 'Manual',
      ServiceStartType.disabled => 'Disabled',
      ServiceStartType.unknown => 'Unknown',
    };
    return delayed && type == ServiceStartType.automatic
        ? '$base (Delayed)'
        : base;
  }

  String get logonLabel {
    final String value = logonAs.toLowerCase();
    if (value.contains('localsystem')) return 'LocalSystem';
    if (value.contains('networkservice')) return 'Network Service';
    if (value.contains('localservice')) return 'Local Service';
    return logonAs.isEmpty ? 'Unknown' : logonAs;
  }

  WindowsService copyWith({ServiceRunState? runState}) => WindowsService(
        name: name,
        displayName: displayName,
        runState: runState ?? this.runState,
        startType: startType,
        delayedAutoStart: delayedAutoStart,
        logonAs: logonAs,
        processId: processId,
        binaryPath: binaryPath,
        isDriver: isDriver,
        protectionReason: protectionReason,
      );

  @override
  List<Object?> get props => <Object?>[
        name,
        displayName,
        runState,
        startType,
        delayedAutoStart,
        logonAs,
        processId,
        binaryPath,
        isDriver,
        protectionReason,
      ];
}
