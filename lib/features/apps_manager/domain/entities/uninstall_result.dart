/// What happened when the uninstaller was asked to remove an app.
///
/// Exit codes are kept because MSI and vendor uninstallers mean different
/// things by them, and "1605" is not the same story as "1602".
enum UninstallOutcome {
  success,
  successRebootRequired,
  cancelledByUser,
  alreadyRemoved,
  accessDenied,
  notFound,
  failed,
  unsupported,
}

class UninstallResult {
  const UninstallResult(
    this.outcome, {
    this.exitCode,
    this.command,
    this.detail,
  });

  final UninstallOutcome outcome;
  final int? exitCode;
  final String? command;
  final String? detail;

  bool get isSuccess =>
      outcome == UninstallOutcome.success ||
      outcome == UninstallOutcome.successRebootRequired;

  @override
  String toString() =>
      'UninstallResult($outcome, exit: $exitCode, command: $command)';
}
