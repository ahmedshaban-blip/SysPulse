import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/core/windows/startup_registration_service.dart';
import 'package:syspulse/core/windows/startup_task_command.dart';

const String _exe = r'C:\Program Files\SysPulse\syspulse.exe';

void main() {
  group('the Windows startup entry is a highest-privilege logon task', () {
    test('create asks schtasks for ONLOGON with the HIGHEST run level', () {
      final List<String> args =
          StartupTaskCommand(executable: _exe).createArguments();
      expect(args.first, '/Create');
      expect(args[args.indexOf('/TN') + 1], StartupTaskCommand.taskName);
      expect(args[args.indexOf('/SC') + 1], 'ONLOGON');
      expect(args[args.indexOf('/RL') + 1], 'HIGHEST');
      expect(args[args.indexOf('/TR') + 1], '"$_exe" --startup');
      expect(args, contains('/F'));
    });

    test('delete names the same task', () {
      final List<String> args =
          StartupTaskCommand(executable: _exe).deleteArguments();
      expect(args.first, '/Delete');
      expect(args[args.indexOf('/TN') + 1], StartupTaskCommand.taskName);
    });

    test('the task command line is read back from schtasks output', () {
      const String output = 'Folder: \\\r\n'
          'HostName:                             SYSPULSE\r\n'
          'TaskName:                             \\SysPulse\r\n'
          'Task To Run:                          "$_exe" --startup\r\n'
          'Scheduled Task State:                 Enabled\r\n';
      expect(
        StartupTaskCommand.commandFromQuery(output),
        '"$_exe" --startup',
      );
      expect(StartupTaskCommand.commandFromQuery('TaskName: \\SysPulse'), isNull);
    });

    test('setEnabled reports what schtasks did, not what it asked for', () async {
      final List<List<String>> calls = <List<String>>[];
      final StartupRegistrationService ok = StartupRegistrationService(
        executablePath: _exe,
        runTask: (List<String> args) async {
          calls.add(args);
          return ProcessResult(1, 0, '', '');
        },
      );
      expect(await ok.setEnabled(true), isTrue);
      expect(calls.single, contains('/Create'));

      final StartupRegistrationService refused = StartupRegistrationService(
        executablePath: _exe,
        runTask: (List<String> args) async => ProcessResult(2, 5, '', 'denied'),
      );
      expect(await refused.setEnabled(true), isFalse);
    });

    test('a missing task reads as disabled', () async {
      final StartupRegistrationService service = StartupRegistrationService(
        executablePath: _exe,
        runTask: (List<String> args) async => ProcessResult(3, 1, '', ''),
      );
      expect(await service.registeredCommand(), isNull);
      expect(await service.isEnabled(), isFalse);
    });
  });
}
