import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/features/windows_update/data/reg_export_key_backup.dart';
import 'package:syspulse/features/windows_update/data/schtasks_system_writer.dart';
import 'package:syspulse/features/windows_update/data/shared_prefs_windows_update_store.dart';
import 'package:syspulse/features/windows_update/domain/entities/registry_write_outcome.dart';
import 'package:syspulse/features/windows_update/domain/repositories/windows_update_registry_control.dart';
import 'package:syspulse/features/windows_update/domain/repositories/windows_update_key_backup.dart';
import 'package:syspulse/features/windows_update/domain/repositories/windows_update_system_writer.dart';
import 'package:syspulse/features/windows_update/presentation/cubit/windows_update_cubit.dart';

import 'fake_update_dependencies.dart';

/// The two protected keys: an administrator write comes back access denied, so
/// the value has to be written as SYSTEM, and the page has to say which Win32
/// code came back when even that fails.
class DeniedRegistry implements WindowsUpdateRegistryControl {
  DeniedRegistry(this.values, {this.denied = true});

  final Map<String, int> values;
  bool denied;
  int reads = 0;

  @override
  Future<int?> readStart(String serviceName) async {
    reads++;
    return values[serviceName];
  }

  @override
  Future<RegistryWriteOutcome> writeStart(
    String serviceName,
    int startValue,
  ) async {
    if (denied) return const RegistryWriteOutcome.failed(5);
    values[serviceName] = startValue;
    return const RegistryWriteOutcome.ok();
  }
}

/// Writes the value the way the SYSTEM task would, and says whether it worked.
class FakeSystemWriter implements WindowsUpdateSystemWriter {
  FakeSystemWriter(this.values, {this.works = true});

  final Map<String, int> values;
  bool works;
  final List<String> writes = <String>[];

  @override
  Future<SystemWriteResult> writeStart(
      String serviceName, int startValue) async {
    if (!works) {
      return const SystemWriteResult(false,
          detail: 'the SYSTEM task did not start (1)');
    }
    writes.add('$serviceName:$startValue');
    values[serviceName] = startValue;
    return const SystemWriteResult(true);
  }
}

/// Records the copy taken before a SYSTEM write.
class FakeBackup implements WindowsUpdateKeyBackup {
  final List<String> exported = <String>[];

  String pathFor(String serviceName) =>
      'C:\\Users\\Ahmed\\AppData\\Roaming\\SysPulse\\service-keys'
      '\\$serviceName-20261224-090507.reg';

  @override
  Future<String?> exportKey(String serviceName) async {
    exported.add(serviceName);
    return pathFor(serviceName);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  Future<WindowsUpdateCubit> open(
    FakeServiceControl services,
    DeniedRegistry registry,
    FakeSystemWriter system, {
    FakeBackup? backup,
  }) async {
    final WindowsUpdateCubit cubit = WindowsUpdateCubit(
      store: SharedPrefsWindowsUpdateStore(
        await SharedPreferences.getInstance(),
      ),
      services: services,
      isElevated: () => true,
      now: () => DateTime(2026, 12, 24, 9),
      registry: registry,
      system: system,
      backup: backup,
    );
    await cubit.load();
    return cubit;
  }

  FakeServiceControl refusingTwo() =>
      FakeServiceControl()..refusing.addAll(<String>['DoSvc', 'WaaSMedicSvc']);

  test('a key that denies an administrator is disabled as SYSTEM', () async {
    final Map<String, int> values = <String, int>{
      'DoSvc': 3,
      'WaaSMedicSvc': 3
    };
    final FakeSystemWriter system = FakeSystemWriter(values);
    final WindowsUpdateCubit cubit = await open(
      refusingTwo(),
      DeniedRegistry(values),
      system,
    );
    addTearDown(cubit.close);

    await cubit.disableServices();

    expect(system.writes, containsAll(<String>['DoSvc:4', 'WaaSMedicSvc:4']));
    expect(values['DoSvc'], 4);
    expect(cubit.state.stillEnabled, isEmpty);
  });

  test('the reason names the Win32 code Windows returned', () async {
    final Map<String, int> values = <String, int>{
      'DoSvc': 3,
      'WaaSMedicSvc': 3
    };
    final WindowsUpdateCubit cubit = await open(
      refusingTwo(),
      DeniedRegistry(values),
      FakeSystemWriter(values, works: false),
    );
    addTearDown(cubit.close);

    await cubit.disableServices();

    expect(cubit.state.stillEnabled, <String>['DoSvc', 'WaaSMedicSvc']);
    expect(cubit.state.errorMessage, contains('error 5'));
    expect(cubit.state.errorMessage, contains('access denied'));
    expect(cubit.state.errorMessage, contains('DoSvc'));
  });

  test('restore puts the original Start value back as SYSTEM', () async {
    final Map<String, int> values = <String, int>{
      'DoSvc': 3,
      'WaaSMedicSvc': 2
    };
    final FakeSystemWriter system = FakeSystemWriter(values);
    final WindowsUpdateCubit cubit = await open(
      refusingTwo(),
      DeniedRegistry(values),
      system,
    );
    addTearDown(cubit.close);

    await cubit.disableServices();
    system.writes.clear();
    await cubit.restore();

    expect(system.writes, containsAll(<String>['DoSvc:3', 'WaaSMedicSvc:2']));
    expect(values['DoSvc'], 3);
    expect(values['WaaSMedicSvc'], 2);
  });

  test('the key is copied before the SYSTEM write, and the path is shown',
      () async {
    final Map<String, int> values = <String, int>{
      'DoSvc': 3,
      'WaaSMedicSvc': 3
    };
    final FakeBackup backup = FakeBackup();
    final WindowsUpdateCubit cubit = await open(
      refusingTwo(),
      DeniedRegistry(values),
      FakeSystemWriter(values),
      backup: backup,
    );
    addTearDown(cubit.close);

    await cubit.disableServices();

    expect(backup.exported, <String>['DoSvc', 'WaaSMedicSvc']);
    expect(cubit.state.keyBackups, <String>[
      backup.pathFor('DoSvc'),
      backup.pathFor('WaaSMedicSvc'),
    ]);
  });

  test('a key an administrator can write is not exported', () async {
    final Map<String, int> values = <String, int>{};
    final FakeBackup backup = FakeBackup();
    final WindowsUpdateCubit cubit = await open(
      FakeServiceControl(),
      DeniedRegistry(values),
      FakeSystemWriter(values),
      backup: backup,
    );
    addTearDown(cubit.close);

    await cubit.disableServices();

    expect(backup.exported, isEmpty);
  });

  test('reg export names the key and the file, and keeps a real file',
      () async {
    final List<List<String>> calls = <List<String>>[];
    final Directory folder = Directory.systemTemp.createTempSync('syspulse');
    addTearDown(() => folder.deleteSync(recursive: true));
    final RegExportKeyBackup backup = RegExportKeyBackup(
      run: (List<String> args) async {
        calls.add(args);
        File(args[2]).writeAsStringSync('Windows Registry Editor Version 5.00');
        return ProcessResult(1, 0, '', '');
      },
      folder: () async => folder,
      now: () => DateTime(2026, 12, 24, 9, 5, 7),
    );

    final String? path = await backup.exportKey('DoSvc');

    expect(path, isNotNull);
    expect(p.basename(path!), 'DoSvc-20261224-090507.reg');
    expect(calls.single.first, 'export');
    expect(
      calls.single[1],
      r'HKLM\SYSTEM\CurrentControlSet\Services\DoSvc',
    );
    expect(calls.single.last, '/y');
  });

  test('the SYSTEM task is created, run and deleted in that order', () async {
    final List<List<String>> calls = <List<String>>[];
    final SchTasksSystemWriter writer = SchTasksSystemWriter(
      run: (List<String> args) async {
        calls.add(args);
        return ProcessResult(1, 0, '', '');
      },
    );

    final SystemWriteResult result = await writer.writeStart('DoSvc', 4);

    expect(result.ok, isTrue);
    expect(calls.first.first, '/Create');
    expect(calls.first, contains('/RU'));
    expect(calls.first[calls.first.indexOf('/RU') + 1], 'SYSTEM');
    expect(calls.first, contains('HIGHEST'));
    expect(calls.first.last, '/F');
    expect(calls[1], <String>['/Run', '/TN', SchTasksSystemWriter.taskName]);
    expect(calls.last.first, '/Delete');
  });
}
