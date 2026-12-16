/// Value types shared by the engine and the UI. Everything here is a plain
/// object so it can cross an isolate boundary unchanged.
library;

/// One process, sampled once.
class ProcSample {
  const ProcSample({
    required this.pid,
    required this.exePath,
    required this.name,
    required this.workingSetBytes,
    required this.cpuTime100ns,
    required this.hasWindow,
  });

  final int pid;
  final String exePath;
  final String name;
  final int workingSetBytes;

  /// Kernel plus user time, in 100 ns units, cumulative since the process
  /// started. The UI turns two samples into a percentage.
  final int cpuTime100ns;

  /// True when this pid owns a visible top level window.
  final bool hasWindow;
}

/// Every process that shares one executable, shown as one row.
class AppGroup {
  const AppGroup({
    required this.key,
    required this.exePath,
    required this.name,
    required this.pids,
    required this.workingSetBytes,
    required this.cpuPercent,
    required this.hasWindow,
    required this.isProtected,
  });

  final String key;
  final String exePath;
  final String name;
  final List<int> pids;
  final int workingSetBytes;

  /// Share of all cores, 0 to 100.
  final double cpuPercent;
  final bool hasWindow;
  final bool isProtected;

  int get processCount => pids.length;
}

/// Machine level numbers for the telemetry header and the hero card.
class Telemetry {
  const Telemetry({
    required this.cpuPercent,
    required this.ramUsedBytes,
    required this.ramTotalBytes,
    required this.diskFreeBytes,
    required this.diskTotalBytes,
    required this.ownPid,
    required this.ownWorkingSetBytes,
    required this.cpuHistory,
    required this.ramHistory,
  });

  final double cpuPercent;
  final int ramUsedBytes;
  final int ramTotalBytes;
  final int diskFreeBytes;
  final int diskTotalBytes;
  final int ownPid;
  final int ownWorkingSetBytes;

  /// One entry per second, oldest first.
  final List<double> cpuHistory;
  final List<double> ramHistory;

  double get ramPercent => ramTotalBytes == 0 ? 0 : ramUsedBytes / ramTotalBytes * 100;

  double get diskFreePercent => diskTotalBytes == 0 ? 0 : diskFreeBytes / diskTotalBytes * 100;

  static const Telemetry empty = Telemetry(
    cpuPercent: 0,
    ramUsedBytes: 0,
    ramTotalBytes: 0,
    diskFreeBytes: 0,
    diskTotalBytes: 0,
    ownPid: 0,
    ownWorkingSetBytes: 0,
    cpuHistory: <double>[],
    ramHistory: <double>[],
  );
}

/// Number formatting. Units are never baked in here: the UI prints the unit
/// next to every value, because a bare number is not a label.
class Fmt {
  const Fmt._();

  static String _group(String digits) {
    final StringBuffer out = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
      out.write(digits[i]);
    }
    return out.toString();
  }

  static String int0(int value) => _group(value.abs().toString());

  /// Megabytes, no unit.
  static String mb(int bytes) => _group((bytes / (1024 * 1024)).round().abs().toString());

  /// Gigabytes with one decimal, no unit.
  static String gb(int bytes) => (bytes / (1024 * 1024 * 1024)).toStringAsFixed(1);

  /// Whole gigabytes, no unit. Used where space is tight.
  static String gb0(int bytes) => (bytes / (1024 * 1024 * 1024)).round().toString();

  /// One decimal percentage, no unit.
  static String pct(double value) => value.clamp(0, 100).toStringAsFixed(1);

  /// One decimal percentage without trailing .0 for whole numbers.
  static String pctShort(double value) {
    final double v = value.clamp(0, 100);
    final String s = v.toStringAsFixed(1);
    return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
  }
}
