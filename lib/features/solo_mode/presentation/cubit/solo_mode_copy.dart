import '../../domain/entities/solo_group.dart';
import '../../domain/entities/solo_mode.dart';
import '../../domain/entities/solo_process.dart';
import '../../domain/entities/solo_session.dart';
import '../../domain/entities/solo_skip.dart';
import '../../domain/solo_protection_catalog.dart';

/// The rows the page shows and the lines it says. Pure functions, so the cubit
/// stays about state.

List<SoloGroup> groupsFrom(List<SoloProcess> running, SoloSession session) {
  final Map<String, List<int>> byName = <String, List<int>>{};
  for (final SoloProcess process in running) {
    byName
        .putIfAbsent(process.executableName, () => <int>[])
        .add(process.pid);
  }
  final List<String> names = byName.keys.toList()
    ..sort((String a, String b) => a.toLowerCase().compareTo(b.toLowerCase()));
  return <SoloGroup>[
    for (final String name in names)
      SoloGroup(
        executableName: name,
        pids: byName[name]!..sort(),
        isSelected: session.selected
            .contains(SoloProtectionCatalog.normalize(name)),
        isAllowed:
            session.allowList.contains(SoloProtectionCatalog.normalize(name)),
        isProtected: SoloProtectionCatalog.isProtected(
          SoloProcess(pid: byName[name]!.first, executableName: name),
        ),
      ),
  ];
}

/// A protected app the user picked is reported once, by name.
List<SoloSkip> protectedSkips(
  List<SoloProcess> running,
  SoloSession session,
) {
  final List<SoloSkip> skips = <SoloSkip>[];
  final Set<String> seen = <String>{};
  for (final SoloProcess process in running) {
    final String name =
        SoloProtectionCatalog.normalize(process.executableName);
    final bool picked = session.selected.contains(name) ||
        session.allowList.contains(name);
    if (!picked || !seen.add(name)) continue;
    if (SoloProtectionCatalog.isProtected(process)) {
      skips.add(
        SoloSkip(executableName: name, reason: SoloSkipReason.protected),
      );
    }
  }
  return skips;
}

String confirmLine(Map<String, List<int>> plan) {
  if (plan.isEmpty) {
    return 'Nothing would close. Confirm to continue.';
  }
  final int processes = plan.values
      .fold(0, (int sum, List<int> pids) => sum + pids.length);
  return 'Confirm: ${plan.length} apps ($processes processes) will close.';
}

String startLine(SoloSession session, List<SoloSkip> skipped) {
  final StringBuffer buffer = StringBuffer();
  if (session.mode == SoloMode.close) {
    buffer.write('Closed ${session.closed.length} apps. '
        'Closing an app cannot be undone.');
  } else {
    buffer.write('Solo Mode is on: ${session.frozen.length} apps frozen, '
        '${session.selected.length} kept.');
  }
  final List<String> failed = skipped
      .map((SoloSkip s) => s.executableName)
      .toSet()
      .toList()
    ..sort();
  if (failed.isNotEmpty) {
    buffer.write(' Refused or failed: ${failed.join(', ')}.');
  }
  return buffer.toString();
}
