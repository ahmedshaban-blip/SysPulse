import '../../domain/entities/service_action_result.dart';
import '../../domain/entities/windows_service.dart';
import 'service_action_kind.dart';

/// All user-facing copy for a service action, in one place.
class ServiceActionMessages {
  const ServiceActionMessages._();

  static String success(
    ServiceActionKind kind,
    WindowsService service, {
    String? startupLabel,
  }) {
    return switch (kind) {
      ServiceActionKind.start => 'Started "${service.displayName}".',
      ServiceActionKind.stop => 'Stopped "${service.displayName}".',
      ServiceActionKind.restart => 'Restarted "${service.displayName}".',
      ServiceActionKind.startupType =>
        'Set "${service.displayName}" to ${startupLabel ?? service.startupLabel}.',
    };
  }

  /// Dialog title verb for one action.
  static String label(ServiceActionKind kind) => switch (kind) {
        ServiceActionKind.start => 'Start',
        ServiceActionKind.stop => 'Stop',
        ServiceActionKind.restart => 'Restart',
        ServiceActionKind.startupType => 'Change startup type for',
      };

  static String failure(ServiceActionResult result, WindowsService service) {
    final String name = service.displayName;
    return switch (result.outcome) {
      ServiceActionOutcome.accessDenied =>
        'Windows denied the change. Elevate SysPulse with UAC and try again.',
      ServiceActionOutcome.disabled =>
        '"$name" is disabled. Set its startup type to Manual or Automatic first.',
      ServiceActionOutcome.dependenciesRunning =>
        'Other services depend on "$name". Stop those first.',
      ServiceActionOutcome.notActive => '"$name" is already stopped.',
      ServiceActionOutcome.alreadyRunning => '"$name" is already running.',
      ServiceActionOutcome.notFound => 'Windows could not find "$name".',
      ServiceActionOutcome.cannotAcceptControl =>
        '"$name" did not stop in time. Windows refused the control request.',
      ServiceActionOutcome.unsupported => 'SysPulse cannot control "$name".',
      ServiceActionOutcome.success => '',
      ServiceActionOutcome.failed =>
        'Windows refused the change (code ${result.win32Code}).',
    };
  }

  static String refusal(WindowsService service) {
    if (!service.canBeControlled) {
      return '"${service.displayName}" is a driver. Drivers stay read-only in SysPulse.';
    }
    return '"${service.displayName}" is protected by Windows. '
        'Turn on Advanced mode to change it.';
  }
}
