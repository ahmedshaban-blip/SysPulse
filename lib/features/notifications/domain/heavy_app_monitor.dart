import 'entities/heavy_app_sample.dart';
import 'entities/heavy_event.dart';
import 'entities/heavy_thresholds.dart';

/// Watches the poll and reports crossings, not polls: an app that stays heavy
/// is heavy once, and only a real recovery re-arms it.
class HeavyAppMonitor {
  HeavyAppMonitor({required this.thresholds});

  /// The thresholds the settings hold. Read at every poll, so a change in the
  /// Monitoring section takes effect on the next one.
  HeavyThresholds thresholds;

  final Set<String> _armed = <String>{};

  /// The crossings in this poll, with the cost each app reached.
  List<HeavyEvent> observe(List<HeavyAppSample> samples, DateTime at) {
    final List<HeavyEvent> crossings = <HeavyEvent>[];
    for (final HeavyAppSample sample in samples) {
      final bool heavy = thresholds.isHeavy(sample);
      if (!heavy) {
        // A real recovery is what re-arms the app.
        _armed.remove(sample.executableName);
        continue;
      }
      if (!_armed.add(sample.executableName)) continue;
      crossings.add(
        HeavyEvent(
          executableName: sample.executableName,
          cpuPercent: sample.cpuPercent,
          memoryMb: sample.memoryMb,
          at: at,
        ),
      );
    }
    return crossings;
  }

  bool isHeavy(String executableName) => _armed.contains(executableName);

  /// The app exited, so the next time it goes heavy is a new crossing.
  void forget(String executableName) => _armed.remove(executableName);

  /// A fresh session starts with nothing armed.
  void rearm() => _armed.clear();
}
