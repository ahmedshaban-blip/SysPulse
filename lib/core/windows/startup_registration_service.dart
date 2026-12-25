import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:path/path.dart' as p;
import 'package:win32/win32.dart';

import '../../features/settings/domain/entities/startup_status.dart';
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
  StartupRegistrationService({
    String? executablePath,
    TaskRunner? runTask,
    String? userName,
  })  : _executablePath = executablePath,
        _userName = userName,
        _runTask = runTask ?? _runSchtasks,
        _injectedRunner = runTask != null;

  static const String taskName = StartupTaskCommand.taskName;
  static const String valueName = 'SysPulse';
  static const String runKeyPath =
      r'Software\Microsoft\Windows\CurrentVersion\Run';
  static const String startupArgument = StartupTaskCommand.startupArgument;

  /// The argument the installer passes to have the app register the task.
  static const String registerArgument = '--register-startup';
  static const String highestPrivilegeFlag =
      StartupTaskCommand.highestPrivilegeFlag;

  final String? _executablePath;
  final String? _userName;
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

  /// The task as Windows has it: registered or not, which exe it runs, and how
  /// its last run went. A checkbox cannot tell the difference between "on" and
  /// "on, but pointing at a copy that no longer exists".
  Future<StartupStatus> status() async {
    if (!_onWindows) return const StartupStatus.missing();
    final ProcessResult result = await _runTask(_command.queryArguments());
    if (result.exitCode != 0) return const StartupStatus.missing();
    final String output = '${result.stdout}';
    final String? command = StartupTaskCommand.commandFromQuery(output);
    if (command == null) return const StartupStatus.missing();
    final String? xml = await _taskDefinition();
    return StartupStatus(
      health: StartupTaskCommand.matchesExecutable(command, executablePath)
          ? StartupHealth.healthy
          : StartupHealth.stalePath,
      commandLine: command,
      lastRunAt: StartupTaskCommand.fieldFromQuery(output, 'last run time'),
      lastResult: StartupTaskCommand.fieldFromQuery(output, 'last result'),
      highestPrivilege:
          xml == null ? null : StartupTaskCommand.runsElevated(xml),
      startsOnBattery:
          xml == null ? null : StartupTaskCommand.startsOnBattery(xml),
    );
  }

  /// The task's own definition. The run level and the power conditions are
  /// written down there and nowhere else: `schtasks /Query /V` shows neither,
  /// which is how an entry that Windows would skip on battery looked healthy.
  Future<String?> _taskDefinition() async {
    final ProcessResult result = await _runTask(_command.xmlQueryArguments());
    if (result.exitCode != 0) return null;
    final String xml = '${result.stdout}';
    return xml.contains('<Task') ? xml : null;
  }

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
    // The XML form is the one that leaves the scheduler's "only on AC power"
    // default behind. When Windows will not take it, the plain command still
    // leaves a working entry, and the caller re-reads the task either way.
    if (await _createFromXml()) return removedLegacy;
    final ProcessResult result = await _runTask(_command.createArguments());
    return removedLegacy && result.exitCode == 0;
  }

  /// Writes the task definition and asks Windows to create the task from it.
  Future<bool> _createFromXml() async {
    final String user = _currentUser();
    if (user.isEmpty) return false;
    Directory? temporary;
    try {
      temporary = Directory.systemTemp.createTempSync('syspulse_task');
      final File file =
          File(p.join(temporary.path, StartupTaskCommand.xmlFileName));
      file.writeAsBytesSync(
        StartupTaskCommand.utf16le(_command.taskXml(userId: user)),
        flush: true,
      );
      final ProcessResult result =
          await _runTask(_command.createFromXmlArguments(file.path));
      return result.exitCode == 0;
    } on Object {
      return false;
    } finally {
      try {
        temporary?.deleteSync(recursive: true);
      } on Object {
        // A leftover temp folder is not worth failing a registration over.
      }
    }
  }

  /// `DOMAIN\User` for the account whose sign-in starts the app.
  String _currentUser() {
    final String? given = _userName;
    if (given != null && given.isNotEmpty) return given;
    final String name = Platform.environment['USERNAME'] ?? '';
    if (name.isEmpty) return '';
    final String domain = Platform.environment['USERDOMAIN'] ?? '';
    return domain.isEmpty ? name : '$domain\\$name';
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
