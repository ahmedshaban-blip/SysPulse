part of 'settings_cubit.dart';

/// Data and Advanced: the settings document in and out, and the log files.
extension SettingsCubitTransfer on SettingsCubit {
  Future<void> setLogRetentionDays(int days) => _apply(
        state.snapshot.copyWith(
          data: state.data.copyWith(
            logRetentionDays: SettingsLimits.retention(days),
          ),
        ),
      );

  Future<void> setDiagnosticsEnabled(bool value) => _apply(
        state.snapshot.copyWith(
          advanced: state.advanced.copyWith(diagnosticsEnabled: value),
        ),
        message: value
            ? 'Diagnostics are on. SysPulse records more detail in its log.'
            : 'Diagnostics are off.',
      );

  /// The settings as a document the user can keep, mail to themselves or paste
  /// into another machine.
  Future<String> exportSettings() async {
    final String document = encodeSettings(state.snapshot);
    _showDocument(
      document,
      'Settings exported as JSON. It is on your clipboard and below.',
    );
    return document;
  }

  /// Reads a document over the current settings. False means nothing usable was
  /// in it, and the settings on screen were left exactly as they were.
  Future<bool> importSettings(String raw) async {
    final SettingsSnapshot? next = decodeSettings(raw, state.snapshot);
    if (next == null) {
      _say('That is not a SysPulse settings document, so nothing changed.');
      return false;
    }
    await _apply(next, message: 'Settings imported.');
    return true;
  }

  Future<void> clearLog() async {
    try {
      await logs.clear();
    } catch (error) {
      if (isClosed) return;
      _say('The log files could not be cleared: $error');
      return;
    }
    if (isClosed) return;
    _say('Log files cleared from $logPath.');
  }

  Future<void> exportLog() async {
    final String path;
    try {
      path = await logs.export();
    } catch (error) {
      if (isClosed) return;
      _say('The log could not be exported: $error');
      return;
    }
    if (isClosed) return;
    _say('Log exported to $path');
  }
}
