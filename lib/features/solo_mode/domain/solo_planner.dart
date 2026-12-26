import 'entities/solo_action.dart';
import 'entities/solo_mode.dart';
import 'entities/solo_process.dart';
import 'entities/solo_session.dart';
import 'solo_protection_catalog.dart';

/// Who survives a Solo session and who does not. One pure place, so the page,
/// the cubit and the tests cannot disagree about it.
class SoloPlanner {
  const SoloPlanner();

  /// How far up the parent chain an app is followed before giving up.
  static const int maxDepth = 32;

  SoloAction decide(
    SoloProcess process,
    SoloSession session,
    List<SoloProcess> running,
  ) {
    if (SoloProtectionCatalog.isProtected(process)) {
      return SoloAction.skipProtected;
    }
    if (_isKept(process, session, running)) return SoloAction.keep;
    if (session.mode == SoloMode.freeze && !process.hasVisibleWindow) {
      // No window, nothing to put away: these are the helpers behind the
      // shell, the audio stack and the file system, and suspending them is felt
      // as a stalled machine rather than a tidier desktop.
      return SoloAction.keep;
    }
    return session.mode == SoloMode.freeze
        ? SoloAction.freeze
        : SoloAction.close;
  }

  /// The processes a freeze session would suspend, lowest pid first.
  List<SoloProcess> targets(List<SoloProcess> running, SoloSession session) {
    final List<SoloProcess> chosen = running
        .where(
            (SoloProcess p) => decide(p, session, running) == SoloAction.freeze)
        .toList()
      ..sort((SoloProcess a, SoloProcess b) => a.pid.compareTo(b.pid));
    return chosen;
  }

  /// What a close session would end, as executable -> pids, both sorted.
  Map<String, List<int>> closePlan(
    List<SoloProcess> running,
    SoloSession session,
  ) {
    final Map<String, List<int>> plan = <String, List<int>>{};
    for (final SoloProcess process in running) {
      if (decide(process, session, running) != SoloAction.close) continue;
      plan.putIfAbsent(process.executableName, () => <int>[]).add(process.pid);
    }
    for (final List<int> pids in plan.values) {
      pids.sort();
    }
    final List<String> keys = plan.keys.toList()..sort();
    return <String, List<int>>{
      for (final String key in keys) key: plan[key]!,
    };
  }

  /// Selected, allow-listed, or a descendant of one of them.
  bool _isKept(
    SoloProcess process,
    SoloSession session,
    List<SoloProcess> running,
  ) {
    if (_matches(process.executableName, session)) return true;

    final Map<int, SoloProcess> byPid = <int, SoloProcess>{
      for (final SoloProcess p in running) p.pid: p,
    };
    final Set<int> seen = <int>{process.pid};
    int? parent = process.parentPid;
    for (int depth = 0; depth < maxDepth && parent != null; depth++) {
      if (!seen.add(parent)) return false; // a cycle, not a family
      final SoloProcess? ancestor = byPid[parent];
      if (ancestor == null) return false; // an unknown parent is no parent
      if (_matches(ancestor.executableName, session)) return true;
      parent = ancestor.parentPid;
    }
    return false;
  }

  bool _matches(String executableName, SoloSession session) {
    final String name = SoloProtectionCatalog.normalize(executableName);
    return session.selected.contains(name) || session.allowList.contains(name);
  }
}
