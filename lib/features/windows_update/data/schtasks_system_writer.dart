import 'dart:io';

import '../domain/repositories/windows_update_system_writer.dart';

/// Runs one `reg add` as SYSTEM through a one-shot scheduled task.
///
/// `HKLM\SYSTEM\CurrentControlSet\Services\DoSvc` and `WaaSMedicSvc` are owned
/// by SYSTEM and refuse an administrator write, so the only safe way in without
/// rewriting their ACLs is to let SYSTEM do it. The task is created, run and
/// deleted in that order, and the caller reads the value back to prove it.
class SchTasksSystemWriter implements WindowsUpdateSystemWriter {
  SchTasksSystemWriter({Future<ProcessResult> Function(List<String>)? run})
      : _run = run ?? _schtasks,
        _injected = run != null;

  static const String taskName = 'SysPulseSetServiceStart';

  final Future<ProcessResult> Function(List<String>) _run;
  final bool _injected;

  bool get _onWindows => Platform.isWindows || _injected;

  static Future<ProcessResult> _schtasks(List<String> args) =>
      Process.run('schtasks', args, runInShell: false);

  String regCommand(String serviceName, int startValue) =>
      'reg add HKLM\\SYSTEM\\CurrentControlSet\\Services\\$serviceName'
      ' /v Start /t REG_DWORD /d $startValue /f';

  List<String> createArguments(String serviceName, int startValue) => <String>[
        '/Create',
        '/TN',
        taskName,
        '/TR',
        regCommand(serviceName, startValue),
        '/SC',
        'ONCE',
        '/ST',
        '00:00',
        '/RU',
        'SYSTEM',
        '/RL',
        'HIGHEST',
        '/F',
      ];

  List<String> runArguments() => <String>['/Run', '/TN', taskName];

  List<String> deleteArguments() => <String>['/Delete', '/TN', taskName, '/F'];

  @override
  Future<SystemWriteResult> writeStart(
      String serviceName, int startValue) async {
    if (!_onWindows)
      return const SystemWriteResult(false, detail: 'not Windows');
    final ProcessResult created =
        await _run(createArguments(serviceName, startValue));
    if (created.exitCode != 0) {
      return SystemWriteResult(
        false,
        detail: 'schtasks refused the SYSTEM task (${created.exitCode})',
      );
    }
    final ProcessResult ran = await _run(runArguments());
    // The write is quick, but the task has to actually start first.
    await Future<void>.delayed(const Duration(milliseconds: 900));
    final ProcessResult deleted = await _run(deleteArguments());
    if (ran.exitCode != 0) {
      return SystemWriteResult(
        false,
        detail: 'the SYSTEM task did not start (${ran.exitCode})',
      );
    }
    if (deleted.exitCode != 0) {
      return const SystemWriteResult(
        false,
        detail: 'the SYSTEM task could not be removed afterwards',
      );
    }
    return const SystemWriteResult(true);
  }
}
