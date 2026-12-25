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

    test('the XML leaves the battery-only default behind', () {
      final String xml = StartupTaskCommand(executable: _exe)
          .taskXml(userId: r'DESKTOP\ahmed');
      expect(xml, contains('<DisallowStartIfOnBatteries>false<'));
      expect(xml, contains('<StopIfGoingOnBatteries>false<'));
      expect(xml, contains('<RunLevel>HighestAvailable<'));
      expect(xml, contains('<UserId>DESKTOP\\ahmed<'));
      expect(xml, contains('<LogonTrigger>'));
      expect(xml, contains('<Command>$_exe</Command>'));
      expect(xml, contains('<Arguments>--startup</Arguments>'));
    });

    test('a path with an ampersand is escaped, not broken', () {
      final String xml = StartupTaskCommand(executable: r'C:\Apps\A&B\syspulse.exe')
          .taskXml(userId: 'ahmed');
      expect(xml, contains('A&amp;B'));
      expect(xml, isNot(contains('A&B')));
    });

    test('the task file is UTF-16 with a byte order mark', () {
      final List<int> bytes = StartupTaskCommand.utf16le('<Task/>');
      expect(bytes.take(2).toList(), <int>[0xFF, 0xFE]);
      expect(bytes.length, 2 + '<Task/>'.length * 2);
      expect(bytes.skip(2).take(2).toList(), <int>[0x3C, 0x00]);
    });

    test('creating from XML names the task and the file', () {
      final List<String> args = StartupTaskCommand(executable: _exe)
          .createFromXmlArguments(r'C:\Temp\syspulse_task.xml');
      expect(args.first, '/Create');
      expect(args[args.indexOf('/TN') + 1], StartupTaskCommand.taskName);
      expect(args[args.indexOf('/XML') + 1], r'C:\Temp\syspulse_task.xml');
      expect(args, contains('/F'));
    });

    test('the XML form is tried first, and the plain command is the fallback',
        () async {
      final List<List<String>> calls = <List<String>>[];
      final StartupRegistrationService service = StartupRegistrationService(
        executablePath: _exe,
        userName: r'DESKTOP\ahmed',
        runTask: (List<String> args) async {
          calls.add(args);
          // Windows refuses the XML, accepts the plain command.
          return ProcessResult(0, args.contains('/XML') ? 5 : 0, '', '');
        },
      );

      expect(await service.setEnabled(true), isTrue);
      expect(calls.first, contains('/XML'));
      expect(calls.last, contains('/TR'));
    });

    test('the task definition is read back from its own XML', () {
      const String xml = '<Task version="1.2"><Settings>'
          '<DisallowStartIfOnBatteries>false</DisallowStartIfOnBatteries>'
          '</Settings><Principals><Principal id="Author">'
          '<RunLevel>HighestAvailable</RunLevel>'
          '</Principal></Principals></Task>';
      expect(StartupTaskCommand.runsElevated(xml), isTrue);
      expect(StartupTaskCommand.startsOnBattery(xml), isTrue);
      expect(
        StartupTaskCommand.runsElevated('<RunLevel>LeastPrivilege</RunLevel>'),
        isFalse,
      );
      expect(StartupTaskCommand.startsOnBattery('<Settings/>'), isFalse);
      expect(StartupTaskCommand.elementFromXml('<a> b </a>', 'a'), 'b');
    });

    test('the XML query names the task', () {
      final List<String> args =
          StartupTaskCommand(executable: _exe).xmlQueryArguments();
      expect(args.first, '/Query');
      expect(args[args.indexOf('/TN') + 1], StartupTaskCommand.taskName);
      expect(args, contains('/XML'));
    });

    test('an unquoted command line counts as this build too', () {
      expect(
        StartupTaskCommand.matchesExecutable('$_exe --startup', _exe),
        isTrue,
      );
      expect(
        StartupTaskCommand.matchesExecutable('$_exe --quit', _exe),
        isFalse,
      );
    });
  });
}
