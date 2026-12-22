import 'dart:io';

import '../domain/entities/uninstall_result.dart';
import 'uninstall_command.dart';

/// Runs a prepared removal command and turns the exit code into a story.
///
/// MSI codes are the ones worth naming: 1602 is the user cancelling, 1605 and
/// 1614 mean there was nothing left to remove, 3010 and 1641 mean it worked but
/// Windows wants a reboot.
class Win32AppUninstaller {
  const Win32AppUninstaller();

  Future<UninstallResult> run(UninstallCommand command) async {
    if (!Platform.isWindows) {
      return const UninstallResult(UninstallOutcome.unsupported);
    }
    try {
      final ProcessResult result = await Process.run(
        command.executable,
        command.arguments,
        runInShell: false,
      );
      return mapExitCode(result.exitCode, command.display);
    } on ProcessException catch (error) {
      return UninstallResult(
        UninstallOutcome.notFound,
        command: command.display,
        detail: error.message,
      );
    }
  }

  static UninstallResult mapExitCode(int code, String command) {
    final UninstallOutcome outcome = switch (code) {
      0 => UninstallOutcome.success,
      3010 || 1641 => UninstallOutcome.successRebootRequired,
      1602 => UninstallOutcome.cancelledByUser,
      1605 || 1614 => UninstallOutcome.alreadyRemoved,
      5 => UninstallOutcome.accessDenied,
      1601 => UninstallOutcome.notFound,
      _ => UninstallOutcome.failed,
    };
    return UninstallResult(outcome, exitCode: code, command: command);
  }
}
