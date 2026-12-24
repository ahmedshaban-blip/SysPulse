import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../domain/repositories/windows_update_key_backup.dart';

/// Writes `reg export` output for one service key into the app's own folder.
///
/// The file is a normal .reg a person can double-click, so if Windows turns a
/// protected service back on, recovery does not need SysPulse at all.
class RegExportKeyBackup implements WindowsUpdateKeyBackup {
  RegExportKeyBackup({
    Future<ProcessResult> Function(List<String>)? run,
    Future<Directory?> Function()? folder,
    DateTime Function()? now,
  })  : _run = run ?? _reg,
        _folder = folder ?? _supportFolder,
        _now = now ?? DateTime.now,
        _injected = run != null;

  static const String _servicesKey = r'SYSTEM\CurrentControlSet\Services';

  final Future<ProcessResult> Function(List<String>) _run;
  final Future<Directory?> Function() _folder;
  final DateTime Function() _now;

  /// A test that supplies its own runner stands in for Windows.
  final bool _injected;

  static Future<ProcessResult> _reg(List<String> args) =>
      Process.run('reg', args, runInShell: false);

  static Future<Directory?> _supportFolder() async {
    try {
      final Directory support = await getApplicationSupportDirectory();
      return Directory(p.join(support.path, 'service-keys'));
    } catch (_) {
      return null;
    }
  }

  String fileNameFor(String serviceName, DateTime at) {
    String two(int value) => value.toString().padLeft(2, '0');
    final String stamp = '${at.year}${two(at.month)}${two(at.day)}'
        '-${two(at.hour)}${two(at.minute)}${two(at.second)}';
    return '$serviceName-$stamp.reg';
  }

  List<String> exportArguments(String serviceName, String path) => <String>[
        'export',
        'HKLM\\$_servicesKey\\$serviceName',
        path,
        '/y',
      ];

  @override
  Future<String?> exportKey(String serviceName) async {
    if (!Platform.isWindows && !_injected) return null;
    final Directory? folder = await _folder();
    if (folder == null) return null;
    await folder.create(recursive: true);
    final String path = p.join(folder.path, fileNameFor(serviceName, _now()));
    final ProcessResult result = await _run(exportArguments(serviceName, path));
    if (result.exitCode != 0) return null;
    return File(path).existsSync() ? path : null;
  }
}
