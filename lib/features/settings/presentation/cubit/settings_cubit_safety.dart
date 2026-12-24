part of 'settings_cubit.dart';

/// The Safety section: the confirmations, the restore point, and the two lists
/// that decide what SysPulse is not allowed to touch.
extension SettingsCubitSafety on SettingsCubit {
  Future<void> setConfirmBeforeKill(bool value) => _apply(
        state.snapshot.copyWith(
          safety: state.safety.copyWith(confirmBeforeKill: value),
        ),
      );

  Future<void> setConfirmBeforeFreeze(bool value) => _apply(
        state.snapshot.copyWith(
          safety: state.safety.copyWith(confirmBeforeFreeze: value),
        ),
      );

  Future<void> setRestorePointBeforeCleaning(bool value) => _apply(
        state.snapshot.copyWith(
          safety: state.safety.copyWith(restorePointBeforeCleaning: value),
        ),
        message: value ? strings.restoreOn : strings.restoreOff,
      );

  /// Adds an executable to the do-not-touch list. Windows' own processes are
  /// refused here, because SysPulse could not honour them anyway.
  Future<void> addProtectedProcess(String raw) async {
    final String name = SettingsLimits.executableName(raw);
    if (name.isEmpty) return;
    if (SettingsLimits.isBuiltIn(name)) {
      _say('$name is already protected by Windows and SysPulse. '
          'It can never be killed or frozen.');
      return;
    }
    final List<String> current = state.safety.protectedProcesses;
    if (current.contains(name)) {
      _say(fillTemplate(strings.alreadyOnList, <String, String>{'name': name}));
      return;
    }
    await _apply(
      state.snapshot.copyWith(
        safety: state.safety.copyWith(
          protectedProcesses: <String>[...current, name],
        ),
      ),
      message:
          fillTemplate(strings.addedProtected, <String, String>{'name': name}),
    );
  }

  Future<void> removeProtectedProcess(String raw) async {
    final String name = SettingsLimits.executableName(raw);
    final List<String> next = state.safety.protectedProcesses
        .where((String entry) => entry != name)
        .toList();
    await _apply(
      state.snapshot.copyWith(
        safety: state.safety.copyWith(protectedProcesses: next),
      ),
    );
  }

  /// Adds an executable the confirmations can be skipped for.
  Future<void> addException(String raw) async {
    final String name = SettingsLimits.executableName(raw);
    if (name.isEmpty) return;
    final List<String> current = state.safety.exceptions;
    if (current.contains(name)) {
      _say(fillTemplate(
          strings.alreadyException, <String, String>{'name': name}));
      return;
    }
    await _apply(
      state.snapshot.copyWith(
        safety: state.safety.copyWith(
          exceptions: <String>[...current, name],
        ),
      ),
      message:
          fillTemplate(strings.addedException, <String, String>{'name': name}),
    );
  }

  Future<void> removeException(String raw) async {
    final String name = SettingsLimits.executableName(raw);
    final List<String> next =
        state.safety.exceptions.where((String entry) => entry != name).toList();
    await _apply(
      state.snapshot.copyWith(safety: state.safety.copyWith(exceptions: next)),
    );
  }
}
