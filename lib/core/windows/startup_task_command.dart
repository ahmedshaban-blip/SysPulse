/// The scheduled task that starts SysPulse with Windows, and the schtasks
/// command lines that create, remove and read it.
///
/// A Run key cannot start a program elevated, and SysPulse's manifest asks for
/// an administrator token, so the entry is a logon task with the highest
/// privilege flag: Windows starts it without a UAC prompt at sign-in.
class StartupTaskCommand {
  const StartupTaskCommand({required this.executable});

  static const String taskName = 'SysPulse';
  static const String startupArgument = '--startup';

  /// `schtasks /RL HIGHEST`: run the task with the full administrator token.
  static const String highestPrivilegeFlag = 'HIGHEST';

  final String executable;

  /// The exact command line the task runs.
  String get commandLine => '"${executable.trim()}" $startupArgument';

  List<String> createArguments() => <String>[
        '/Create',
        '/TN',
        taskName,
        '/TR',
        commandLine,
        '/SC',
        'ONLOGON',
        '/RL',
        highestPrivilegeFlag,
        '/F',
      ];

  List<String> deleteArguments() => <String>[
        '/Delete',
        '/TN',
        taskName,
        '/F',
      ];

  List<String> queryArguments() => <String>[
        '/Query',
        '/TN',
        taskName,
        '/FO',
        'LIST',
        '/V',
      ];

  /// True when [commandLine] launches [exe] with the startup argument.
  static bool matchesExecutable(String commandLine, String exe) {
    final quoted = '"${exe.trim()}"';
    final normalized = commandLine.trim();
    if (!normalized.toLowerCase().startsWith(quoted.toLowerCase())) {
      return false;
    }
    return normalized.toLowerCase().contains(startupArgument);
  }

  /// Pulls `Task To Run:` out of `schtasks /Query /FO LIST /V` output.
  static String? commandFromQuery(String output) {
    for (final String line in output.split(RegExp(r'\r?\n'))) {
      final int colon = line.indexOf(':');
      if (colon < 0) continue;
      final String label = line.substring(0, colon).trim().toLowerCase();
      if (label != 'task to run') continue;
      final String value = line.substring(colon + 1).trim();
      return value.isEmpty ? null : value;
    }
    return null;
  }
}
