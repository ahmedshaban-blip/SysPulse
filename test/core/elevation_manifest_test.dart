import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/core/windows/win32_privilege_service.dart';

String _read(String path) => File(path).readAsStringSync();

void main() {
  group('SysPulse always runs as Administrator', () {
    test('the runner manifest asks for requireAdministrator', () {
      final String manifest = _read('windows/runner/syspulse.manifest');
      expect(manifest, contains('requestedExecutionLevel'));
      expect(manifest, contains('level="requireAdministrator"'));
      expect(manifest, isNot(contains('asInvoker')));
    });

    test('the build links that manifest level into the exe', () {
      final String workflow =
          _read('.github/workflows/build-windows-installer.yml');
      expect(workflow, contains('MANIFESTUAC'));
      expect(workflow, contains('requireAdministrator'));
    });

    test('nothing in the elevation path relaunches or exits the app', () {
      final List<String> files = <String>[
        'lib/core/windows/win32_privilege_service.dart',
        'lib/features/windows_update/presentation/cubit/windows_update_cubit.dart',
        'lib/features/windows_update/domain/windows_update_applier.dart',
        'lib/features/windows_update/data/registry_windows_update_registry_control.dart',
      ];
      for (final String path in files) {
        final String source = _read(path);
        expect(source, isNot(contains('ShellExecute')), reason: path);
        expect(source, isNot(contains('exit(')), reason: path);
        expect(source, isNot(contains('Process.start')), reason: path);
        expect(source, isNot(contains("'runas'.toNativeUtf16")), reason: path);
      }
    });

    test('asking for admin reports the token instead of restarting', () async {
      final Win32PrivilegeService service = Win32PrivilegeService();
      expect(await service.requestAdminElevation(), service.isElevated());
      // Reaching this line is the assertion: the process is still here.
      expect(true, isTrue);
    });
  });
}
