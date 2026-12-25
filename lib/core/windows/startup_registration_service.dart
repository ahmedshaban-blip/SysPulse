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

  static const String powerShell = 'powershell';

  /// An argument list that starts with a program name runs that program;
  /// anything else is `schtasks`, which most calls here are.
  static Future<ProcessResult> _runSchtasks(List<String> arguments) {
    if (arguments.isNotEmpty && !arguments.first.startsWith('/')) {
      return Process.run(
        arguments.first,
        arguments.sublist(1),
        runInShell: false,
      );
    }
    return Process.run('schtasks', arguments, runInShell: false);
  }

  /// What Windows said when the last write failed, in its own words.
  String? _lastFailure;
  String? get lastFailure => _lastFailure;

  /// The task's command line, or null when no task is registered.
  Future<String?> registeredCommand() async {
    if (!_onWindows) return null;
    final String? xml = await _taskDefinition();
    if (xml == null) return null;
    final String? command = StartupTaskCommand.commandFromXml(xml);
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
    final String? xml = await _taskDefinition();
    if (xml == null) return const StartupStatus.missing();
    final String? command = StartupTaskCommand.commandFromXml(xml);
    if (command == null) return const StartupStatus.missing();
    // The listing is only used for the last run, and its labels are in the
    // language of the machine, so nothing load-bearing is read from it.
    final ProcessResult result = await _runTask(_command.queryArguments());
    final String output = '${result.stdout}';
    return StartupStatus(
      health: StartupTaskCommand.matchesExecutable(command, executablePath)
          ? StartupHealth.healthy
          : StartupHealth.stalePath,
      commandLine: command,
      lastRunAt: StartupTaskCommand.fieldFromQuery(output, 'last run time'),
      lastResult: StartupTaskCommand.fieldFromQuery(output, 'last result'),
      highestPrivilege: StartupTaskCommand.runsElevated(xml),
      startsOnBattery: StartupTaskCommand.startsOnBattery(xml),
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
    _lastFailure = null;
    final bool removedLegacy = _removeLegacyRunValue();
    if (!enabled) {
      final ProcessResult result = await _runTask(_command.deleteArguments());
      // 0 = deleted, 1 = no such task, which is the state we want anyway.
      return removedLegacy && result.exitCode <= 1;
    }
    // 1. The definition we want, in one call.
    bool created = await _createFromXml();
    if (!created) {
      // 2. The plain command Windows has always accepted, and then the
      //    scheduler settings it leaves at their defaults: a logon task that
      //    only runs on AC power is a task that never starts on a laptop.
      final ProcessResult plain = await _runTask(_command.createArguments());
      created = plain.exitCode == 0;
      if (!created) {
        _note('schtasks /Create', plain);
        return false;
      }
      await _clearBatteryConditions();
    }
    // 3. What Windows reports back decides, not what we asked for. This is the
    //    step that would have caught the entry that was registered and skipped.
    final StartupStatus after = await status();
    if (!after.needsRepair) return removedLegacy;
    _lastFailure ??= _describe(after);
    return false;
  }

  /// Sets the flags the plain command leaves behind, where Windows stores them.
  Future<void> _clearBatteryConditions() async {
    const String script =
        r"$s = Get-ScheduledTask -TaskName 'SysPulse' -ErrorAction Stop; "
        r"$s.Settings.DisallowStartIfOnBatteries = $false; "
        r"$s.Settings.StopIfGoingOnBatteries = $false; "
        r"$s.Settings.StartWhenAvailable = $true; "
        r"Set-ScheduledTask -TaskName 'SysPulse' -Settings $s.Settings "
        r'| Out-Null';
    final ProcessResult result = await _runTask(<String>[
      powerShell,
      '-NoProfile',
      '-NonInteractive',
      '-ExecutionPolicy',
      'Bypass',
      '-Command',
      script,
    ]);
    if (result.exitCode != 0) _note('powershell Set-ScheduledTask', result);
  }

  /// The reason, in words that point at what to change.
  String _describe(StartupStatus status) {
    if (!status.isRegistered) {
      return 'Windows has no SysPulse task after the change.';
    }
    final List<String> problems = <String>[
      if (!status.pointsAtThisBuild)
        'The task runs ${status.commandLine ?? 'another command'}.',
      if (status.highestPrivilege == false)
        'It does not run with administrator rights.',
      if (status.startsOnBattery == false) 'Windows skips it on battery power.',
    ];
    return problems.isEmpty ? 'Windows did not accept the change.' : problems.join(' ');
  }

  /// Keeps Windows' own words about a failed step, trimmed to something a
  /// person can read and send on.
  void _note(String step, ProcessResult result) {
    final String output = '${result.stdout}${result.stderr}'.trim();
    final String cut = output.length > 400 ? output.substring(0, 400) : output;
    final String line =
        '$step exited ${result.exitCode}${cut.isEmpty ? '' : ': $cut'}';
    _lastFailure = _lastFailure == null ? line : '$_lastFailure $line';
  }

  /// Writes the task definition and asks Windows to create the task from it.
  Future<bool> _createFromXml() async {
    final String user = await _currentUser();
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

  /// The account whose sign-in starts the app: its SID when Windows will give
  /// it, because the scheduler matches an identity, and a name can resolve and
  /// still not be the one that logs on (a Microsoft account, an Azure AD
  /// account, a renamed profile). `DOMAIN\User` is the fallback.
  Future<String> _currentUser() async {
    final String? given = _userName;
    if (given != null && given.isNotEmpty) return given;
    final String? sid = await _currentUserSid();
    if (sid != null) return sid;
    final String name = Platform.environment['USERNAME'] ?? '';
    if (name.isEmpty) return '';
    final String domain = Platform.environment['USERDOMAIN'] ?? '';
    return domain.isEmpty ? name : '$domain\\$name';
  }

  /// `S-1-5-21-...` for the account running this process.
  Future<String?> _currentUserSid() async {
    final ProcessResult result = await _runTask(<String>[
      'whoami',
      '/user',
      '/fo',
      'csv',
      '/nh',
    ]);
    if (result.exitCode != 0) return null;
    final RegExpMatch? match =
        RegExp(r'"(S-1-[0-9-]+)"').firstMatch('${result.stdout}');
    return match?.group(1);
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
