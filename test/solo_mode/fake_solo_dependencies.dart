import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/features/solo_mode/data/shared_prefs_solo_selection_store.dart';
import 'package:syspulse/features/solo_mode/domain/entities/solo_process.dart';
import 'package:syspulse/features/solo_mode/domain/repositories/solo_process_controller.dart';
import 'package:syspulse/features/solo_mode/presentation/cubit/solo_mode_cubit.dart';

/// The running machine, in memory. Freeze and close are counted, and either can
/// be told to fail, so the "skipped because it failed" path is real.
class FakeSoloController implements SoloProcessController {
  FakeSoloController(this.processes);

  List<SoloProcess> processes;

  final Set<String> frozen = <String>{};
  final List<int> closedPids = <int>[];
  final List<String> calls = <String>[];

  /// Executables whose freeze Windows refuses.
  final Set<String> freezeFailures = <String>{};

  /// Executables whose freeze throws, the way the safety list does when a name
  /// it protects reaches the engine.
  final Set<String> freezeThrows = <String>{};

  /// When true the machine itself cannot be read.
  bool readThrows = false;

  /// Pids whose close Windows refuses.
  final Set<int> closeFailures = <int>{};

  @override
  Future<List<SoloProcess>> runningProcesses() async {
    snapshotCount++;
    if (readThrows) throw StateError('the process list could not be read');
    return List<SoloProcess>.of(processes);
  }

  @override
  Future<bool> freeze(String executableName) async {
    calls.add('freeze:$executableName');
    if (freezeThrows.contains(executableName)) {
      throw StateError('refused: $executableName');
    }
    if (freezeFailures.contains(executableName)) return false;
    frozen.add(executableName);
    return true;
  }

  /// How many times the machine was read, so a test can prove Start takes one
  /// snapshot rather than one per app.
  int snapshotCount = 0;

  @override
  Future<Map<String, bool>> freezeAll(List<String> executableNames) async {
    final Map<String, bool> results = <String, bool>{};
    for (final String name in executableNames) {
      try {
        results[name] = await freeze(name);
      } catch (_) {
        results[name] = false;
      }
    }
    return results;
  }

  @override
  Future<bool> unfreeze(String executableName) async {
    calls.add('unfreeze:$executableName');
    return frozen.remove(executableName);
  }

  @override
  Future<bool> close(int pid) async {
    calls.add('close:$pid');
    if (closeFailures.contains(pid)) return false;
    closedPids.add(pid);
    processes = processes.where((SoloProcess p) => p.pid != pid).toList();
    return true;
  }
}

/// A running process, for a test that only cares about the tree.
SoloProcess soloProcess(
  int pid,
  String executableName, {
  int? parentPid,
}) =>
    SoloProcess(pid: pid, executableName: executableName, parentPid: parentPid);

/// The cubit wired the way the page wires it: the machine above, and the real
/// store over the mock disk, so persistence is the real thing.
Future<SoloModeCubit> openSolo(FakeSoloController controller) async {
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final SoloModeCubit cubit = SoloModeCubit(
    controller: controller,
    store: SharedPrefsSoloSelectionStore(prefs),
  );
  await cubit.load();
  return cubit;
}
