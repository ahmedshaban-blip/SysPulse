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

  /// The file the task is created from.
  static const String xmlFileName = 'syspulse_task.xml';

  /// The task as Task Scheduler XML.
  ///
  /// `schtasks /Create` applies the scheduler's defaults, and the one that
  /// matters here is "start the task only if the computer is on AC power": a
  /// laptop on battery at sign-in then skips the task without a word, and its
  /// Last Result goes on saying it never ran. XML is the only way to turn that
  /// off.
  String taskXml({required String userId}) {
    final String exe = escapeXml(executable.trim());
    final String user = escapeXml(userId);
    return '<?xml version="1.0" encoding="UTF-16"?>\n'
        '<Task version="1.2" '
        'xmlns="http://schemas.microsoft.com/windows/2004/02/mit/task">\n'
        '  <RegistrationInfo>\n'
        '    <Description>Starts SysPulse at sign-in, elevated, with no UAC '
        'prompt.</Description>\n'
        '  </RegistrationInfo>\n'
        '  <Triggers>\n'
        '    <LogonTrigger>\n'
        '      <Enabled>true</Enabled>\n'
        '      <UserId>$user</UserId>\n'
        '    </LogonTrigger>\n'
        '  </Triggers>\n'
        '  <Principals>\n'
        '    <Principal id="Author">\n'
        '      <UserId>$user</UserId>\n'
        '      <LogonType>InteractiveToken</LogonType>\n'
        '      <RunLevel>HighestAvailable</RunLevel>\n'
        '    </Principal>\n'
        '  </Principals>\n'
        '  <Settings>\n'
        '    <MultipleInstancesPolicy>IgnoreNew</MultipleInstancesPolicy>\n'
        '    <DisallowStartIfOnBatteries>false</DisallowStartIfOnBatteries>\n'
        '    <StopIfGoingOnBatteries>false</StopIfGoingOnBatteries>\n'
        '    <AllowHardTerminate>true</AllowHardTerminate>\n'
        '    <StartWhenAvailable>true</StartWhenAvailable>\n'
        '    <RunOnlyIfNetworkAvailable>false</RunOnlyIfNetworkAvailable>\n'
        '    <IdleSettings>\n'
        '      <StopOnIdleEnd>false</StopOnIdleEnd>\n'
        '      <RestartOnIdle>false</RestartOnIdle>\n'
        '    </IdleSettings>\n'
        '    <AllowStartOnDemand>true</AllowStartOnDemand>\n'
        '    <Enabled>true</Enabled>\n'
        '    <Hidden>false</Hidden>\n'
        '    <RunOnlyIfIdle>false</RunOnlyIfIdle>\n'
        '    <WakeToRun>false</WakeToRun>\n'
        '    <ExecutionTimeLimit>PT0S</ExecutionTimeLimit>\n'
        '    <Priority>7</Priority>\n'
        '  </Settings>\n'
        '  <Actions Context="Author">\n'
        '    <Exec>\n'
        '      <Command>$exe</Command>\n'
        '      <Arguments>$startupArgument</Arguments>\n'
        '    </Exec>\n'
        '  </Actions>\n'
        '</Task>\n';
  }

  /// Task Scheduler reads the XML as UTF-16 with a byte order mark, and rejects
  /// anything else as malformed.
  static List<int> utf16le(String value) {
    final List<int> bytes = <int>[0xFF, 0xFE];
    for (final int unit in value.codeUnits) {
      bytes.add(unit & 0xFF);
      bytes.add((unit >> 8) & 0xFF);
    }
    return bytes;
  }

  static String escapeXml(String value) => value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');

  List<String> createFromXmlArguments(String xmlPath) => <String>[
        '/Create',
        '/TN',
        taskName,
        '/XML',
        xmlPath,
        '/F',
      ];

  /// `schtasks /Query /XML`: the task's own definition, which is the only place
  /// its run level and power conditions are written down.
  List<String> xmlQueryArguments() => <String>[
        '/Query',
        '/TN',
        taskName,
        '/XML',
      ];

  /// The text of one element in a task definition.
  static String? elementFromXml(String xml, String element) {
    final RegExpMatch? match =
        RegExp('<$element>([^<]*)</$element>').firstMatch(xml);
    return match?.group(1)?.trim();
  }

  /// The command line out of a task definition: the command plus its
  /// arguments, which is locale-proof where the listing is not.
  static String? commandFromXml(String xml) {
    final String? exe = elementFromXml(xml, 'Command');
    if (exe == null || exe.isEmpty) return null;
    final String? arguments = elementFromXml(xml, 'Arguments');
    return arguments == null || arguments.isEmpty ? exe : '$exe $arguments';
  }

  /// True when Windows starts the task with the administrator token and no
  /// prompt. `schtasks /Query /V` never shows this; the XML does.
  static bool runsElevated(String xml) =>
      (elementFromXml(xml, 'RunLevel') ?? '').toLowerCase() ==
      'highestavailable';

  /// The scheduler's default is to skip a task on battery power, and only an
  /// explicit false means Windows will start it.
  static bool startsOnBattery(String xml) =>
      (elementFromXml(xml, 'DisallowStartIfOnBatteries') ?? '').toLowerCase() ==
      'false';

  /// True when [commandLine] launches [exe] with the startup argument.
  ///
  /// Windows shows the task's command line quoted when the path has spaces and
  /// unquoted when it does not, so both shapes count as this build.
  static bool matchesExecutable(String commandLine, String exe) {
    final String path = exe.trim().toLowerCase();
    String rest = commandLine.trim().toLowerCase();
    if (rest.startsWith('"$path"')) {
      rest = rest.substring(path.length + 2);
    } else if (rest.startsWith(path)) {
      rest = rest.substring(path.length);
    } else {
      return false;
    }
    return rest.trim().startsWith(startupArgument);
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

  /// Any `Label: value` line out of the same `schtasks` output.
  static String? fieldFromQuery(String output, String label) {
    final String wanted = label.toLowerCase();
    for (final String line in output.split(RegExp(r'\r?\n'))) {
      final int colon = line.indexOf(':');
      if (colon < 0) continue;
      if (line.substring(0, colon).trim().toLowerCase() != wanted) continue;
      final String value = line.substring(colon + 1).trim();
      return value.isEmpty ? null : value;
    }
    return null;
  }
}
