import '../entities/startup_status.dart';

/// SysPulse's own start-with-Windows entry, as Windows really has it.
abstract class StartupRegistration {
  Future<bool> isEnabled();

  /// Registered or not, which exe it runs, and how the last run went.
  Future<StartupStatus> status();

  /// Returns false when Windows refused the write, so the screen can say so
  /// instead of showing a switch that lies.
  Future<bool> setEnabled(bool enabled);

  /// What Windows said when the last write failed, in its own words, so the
  /// screen can show a sentence the user can pass on instead of a shrug.
  String? get lastFailure;
}
