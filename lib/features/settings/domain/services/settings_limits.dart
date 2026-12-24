import '../../../../core/windows/protected_system_whitelist.dart';

/// Every number the settings screen accepts is held inside a range, and every
/// process name is stored the way Windows spells it. One place, so the screen
/// and the cubit can never disagree.
class SettingsLimits {
  const SettingsLimits._();

  static const int refreshMin = 1;
  static const int refreshMax = 60;
  static const int cpuMin = 5;
  static const int cpuMax = 100;
  static const int memoryMinMb = 64;
  static const int memoryMaxMb = 65536;
  static const int retentionMinDays = 1;
  static const int retentionMaxDays = 3650;
  static const int minutesInDay = 1440;

  static int refresh(int seconds) => _clamp(seconds, refreshMin, refreshMax);

  static int cpu(int percent) => _clamp(percent, cpuMin, cpuMax);

  static int memory(int megabytes) =>
      _clamp(megabytes, memoryMinMb, memoryMaxMb);

  static int retention(int days) =>
      _clamp(days, retentionMinDays, retentionMaxDays);

  static int quietMinute(int minutes) =>
      _clamp(minutes, 0, minutesInDay - 1);

  /// `Brave` and `C:\Program Files\Brave\brave.EXE` both become `brave.exe`.
  static String executableName(String raw) {
    final String normalized = ProtectedSystemWhitelist.normalize(raw);
    if (normalized.isEmpty) return '';
    return normalized.endsWith('.exe') ? normalized : '$normalized.exe';
  }

  /// True for the Windows processes SysPulse refuses to touch at all.
  static bool isBuiltIn(String raw) =>
      ProtectedSystemWhitelist.isProtected(executableName(raw));

  static int _clamp(int value, int min, int max) {
    if (value < min) return min;
    if (value > max) return max;
    return value;
  }
}
