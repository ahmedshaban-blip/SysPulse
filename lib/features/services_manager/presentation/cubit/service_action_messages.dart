import '../../domain/entities/service_action_result.dart';
import '../../domain/entities/windows_service.dart';
import '../../../../core/l10n/l10n_fill.dart';
import '../l10n/service_strings.dart';
import 'service_action_kind.dart';

/// All user-facing copy for a service action, in one place.
class ServiceActionMessages {
  const ServiceActionMessages._();

  static String success(
    ServiceActionKind kind,
    WindowsService service,
    ServiceStrings strings, {
    String? startupLabel,
  }) {
    final Map<String, String> values = <String, String>{
      'name': service.displayName,
      'startup': startupLabel ?? service.startupLabel,
    };
    return fillTemplate(
      switch (kind) {
        ServiceActionKind.start => strings.started,
        ServiceActionKind.stop => strings.stopped,
        ServiceActionKind.restart => strings.restarted,
        ServiceActionKind.startupType => strings.startupSet,
      },
      values,
    );
  }

  /// Dialog title verb for one action.
  static String label(ServiceActionKind kind, ServiceStrings strings) =>
      switch (kind) {
        ServiceActionKind.start => strings.start,
        ServiceActionKind.stop => strings.stop,
        ServiceActionKind.restart => strings.restart,
        ServiceActionKind.startupType => strings.changeStartup,
      };

  static String failure(
    ServiceActionResult result,
    WindowsService service,
    ServiceStrings strings,
  ) {
    final Map<String, String> values = <String, String>{
      'name': service.displayName,
      'code': '${result.win32Code}',
    };
    return fillTemplate(
      switch (result.outcome) {
        ServiceActionOutcome.accessDenied => strings.failureAccessDenied,
        ServiceActionOutcome.disabled => strings.failureDisabled,
        ServiceActionOutcome.dependenciesRunning => strings.failureDependencies,
        ServiceActionOutcome.notActive => strings.failureNotActive,
        ServiceActionOutcome.alreadyRunning => strings.failureAlreadyRunning,
        ServiceActionOutcome.notFound => strings.failureNotFound,
        ServiceActionOutcome.cannotAcceptControl =>
          strings.failureProtectedByApp,
        ServiceActionOutcome.unsupported => strings.failureProtectedByApp,
        ServiceActionOutcome.success => '',
        ServiceActionOutcome.failed => strings.failureRefused,
      },
      values,
    );
  }

  static String refusal(WindowsService service, ServiceStrings strings) {
    return fillTemplate(
      service.canBeControlled
          ? strings.refusalProtected
          : strings.refusalDriver,
      <String, String>{'name': service.displayName},
    );
  }
}
