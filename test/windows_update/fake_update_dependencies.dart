import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/features/services_manager/domain/entities/windows_service.dart';
import 'package:syspulse/features/windows_update/data/shared_prefs_windows_update_store.dart';
import 'package:syspulse/features/windows_update/domain/entities/update_service_record.dart';
import 'package:syspulse/features/windows_update/domain/repositories/windows_update_service_control.dart';
import 'package:syspulse/features/windows_update/domain/repositories/windows_update_store.dart';
import 'package:syspulse/features/windows_update/presentation/cubit/windows_update_cubit.dart';

/// The pause value and the restore records, on the real store over the mock
/// disk, so "survives a restart" is tested as a restart.
Future<WindowsUpdateStore> openUpdateStore() async =>
    SharedPrefsWindowsUpdateStore(await SharedPreferences.getInstance());

/// The five services, in memory, with their start type and running state.
/// Every write is counted, so a pause can be proved not to touch them.
class FakeServiceControl implements WindowsUpdateServiceControl {
  FakeServiceControl()
      : startTypes = <String, ServiceStartType>{
          'wuauserv': ServiceStartType.manual,
          'UsoSvc': ServiceStartType.automatic,
          'DoSvc': ServiceStartType.manual,
          'BITS': ServiceStartType.automatic,
          'WaaSMedicSvc': ServiceStartType.manual,
        },
        running = <String, bool>{
          'wuauserv': false,
          'UsoSvc': true,
          'DoSvc': false,
          'BITS': true,
          'WaaSMedicSvc': false,
        };

  final Map<String, ServiceStartType> startTypes;
  final Map<String, bool> running;

  /// Service names whose writes Windows refuses.
  final Set<String> refusing = <String>{};

  final List<String> calls = <String>[];

  @override
  Future<List<UpdateServiceRecord>> readServices() async =>
      <UpdateServiceRecord>[
        for (final String name in startTypes.keys)
          UpdateServiceRecord(
            name: name,
            startType: startTypes[name]!,
            wasRunning: running[name]!,
          ),
      ];

  @override
  Future<bool> setStartType(String name, ServiceStartType type) async {
    calls.add('startType:$name:${type.name}');
    if (refusing.contains(name)) return false;
    startTypes[name] = type;
    return true;
  }

  @override
  Future<bool> stop(String name) async {
    calls.add('stop:$name');
    if (refusing.contains(name)) return false;
    running[name] = false;
    return true;
  }

  @override
  Future<bool> start(String name) async {
    calls.add('start:$name');
    if (refusing.contains(name)) return false;
    running[name] = true;
    return true;
  }
}

/// A cubit wired the way the page wires it: the real store, the fake services,
/// an elevation answer the test controls, and a clock it can move.
Future<WindowsUpdateCubit> openWindowsUpdate({
  required FakeServiceControl services,
  bool elevated = true,
  DateTime Function()? now,
}) async {
  final WindowsUpdateCubit cubit = WindowsUpdateCubit(
    store: await openUpdateStore(),
    services: services,
    isElevated: () => elevated,
    now: now ?? () => DateTime(2026, 12, 24, 9),
  );
  await cubit.load();
  return cubit;
}
