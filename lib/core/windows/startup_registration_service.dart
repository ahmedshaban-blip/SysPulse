import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

import 'startup_task_command.dart';

/// Runs a command line and reports its exit code and output.
typedef TaskRunner = Future<ProcessResult> Function(List<String> arguments);

/// Owns SysPulse's own "start with Windows" entry.
///
/// The entry is a logon scheduled task with the highest privilege flag, so
/// Windows starts the app elevated at sign-in instead of sitting behind a UAC
/// prompt. Everything reads the real task through `schtasks`, so the Settings
/// toggle reports what Windows will actually do. The registered command carries
/// [startupArgument], which tells `main()` to come up with the floating widget
/// on screen and the dashboard closed.
class StartupRegistrationService {
  StartupRegistrationService({String? executablePath, TaskRunner? runTask})
      : _executablePath = executablePath,
        _runTask = runTask ?? _runSchtasks,
        _injectedRunner = runTask != null;

  static const String taskName = StartupTaskCommand.taskName;
  static const String valueName = 'SysPulse';
  static const String runKeyPath =
      r'Software\Microsoft\Windows\CurrentVersion\Run';
  static const String startupArgument = StartupTaskCommand.startupArgument;
  static const String highestPrivilegeFlag =
      StartupTaskCommand.highestPrivilegeFlag;

  final String? _executablePath;
  final TaskRunner _runTask;

  /// A test that supplies its own runner stands in for Windows, so the task
  /// logic is exercised on any host.
  final bool _injectedRunner;

  bool get _onWindows => Platform.isWindows || _injectedRunner;

  String get executablePath => _executablePath ?? Platform.resolvedExecutable;

  StartupTaskCommand get _command =>
      StartupTaskCommand(executable: executablePath);

  /// The exact command line the task runs.
  String commandLineFor(String executable) =>
      StartupTaskCommand(executable: executable).commandLine;

  /// True when [commandLine] launches [executable] with the startup argument.
  static bool matchesExecutable(String commandLine, String executable) =>
      StartupTaskCommand.matchesExecutable(commandLine, executable);

  static Future<ProcessResult> _runSchtasks(List<String> arguments) =>
      Process.run('schtasks', arguments, runInShell: false);

  /// The task's command line, or null when no task is registered.
  Future<String?> registeredCommand() async {
    if (!_onWindows) return null;
    final ProcessResult result = await _runTask(_command.queryArguments());
    if (result.exitCode != 0) return null;
    final String? command =
        StartupTaskCommand.commandFromQuery('${result.stdout}');
    if (command == null) return null;
    return StartupTaskCommand.matchesExecutable(command, executablePath)
        ? command
        : null;
  }

  Future<bool> isEnabled() async => (await registeredCommand()) != null;

  /// Creates or removes the logon task. Returns true only when `schtasks`
  /// reported success, so callers re-read instead of assuming. A Run value left
  /// by an older build is removed either way: it would only add a second,
  /// unelevated launch.
  Future<bool> setEnabled(bool enabled) async {
    if (!_onWindows) return false;
    final bool removedLegacy = _removeLegacyRunValue();
    if (!enabled) {
      final ProcessResult result = await _runTask(_command.deleteArguments());
      // 0 = deleted, 1 = no such task, which is the state we want anyway.
      return removedLegacy && result.exitCode <= 1;
    }
    final ProcessResult result = await _runTask(_command.createArguments());
    return removedLegacy && result.exitCode == 0;
  }

  bool _removeLegacyRunValue() {
    if (!Platform.isWindows) return true;
    final Pointer<Utf16> subKeyPtr = runKeyPath.toNativeUtf16();
    final Pointer<HKEY> hKeyPtr = calloc<HKEY>();
    Pointer<Utf16>? namePtr;
    try {
      if (RegOpenKeyEx(
            HKEY_CURRENT_USER,
            subKeyPtr,
            0,
            KEY_READ | KEY_WRITE,
            hKeyPtr,
          ) !=
          ERROR_SUCCESS) {
        return true;
      }
      namePtr = valueName.toNativeUtf16();
      final int result = RegDeleteValue(hKeyPtr.value, namePtr);
      return result == ERROR_SUCCESS || result == ERROR_FILE_NOT_FOUND;
    } finally {
      if (namePtr != null) free(namePtr);
      RegCloseKey(hKeyPtr.value);
      free(subKeyPtr);
      calloc.free(hKeyPtr);
    }
  }

  /// True when this process was started by the logon task.
  static bool launchedFromStartup(List<String> arguments) =>
      arguments.contains(startupArgument);
}
