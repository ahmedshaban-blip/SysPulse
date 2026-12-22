/// What happened when SysPulse asked Windows to change a service.
///
/// The Win32 code is kept so the UI can be specific ("access denied" is a
/// different message from "service is disabled") instead of a generic failure.
enum ServiceActionOutcome {
  success,
  accessDenied,
  notFound,
  disabled,
  alreadyRunning,
  notActive,
  dependenciesRunning,
  cannotAcceptControl,
  unsupported,
  failed,
}

class ServiceActionResult {
  const ServiceActionResult(this.outcome, {this.win32Code});

  const ServiceActionResult.success()
      : outcome = ServiceActionOutcome.success,
        win32Code = 0;

  final ServiceActionOutcome outcome;
  final int? win32Code;

  bool get isSuccess => outcome == ServiceActionOutcome.success;

  @override
  String toString() => 'ServiceActionResult($outcome, code: $win32Code)';
}
