import 'package:shared_preferences/shared_preferences.dart';

import '../domain/entities/solo_mode.dart';
import '../domain/entities/solo_selection.dart';
import '../domain/entities/solo_session.dart';
import '../domain/repositories/solo_selection_store.dart';

/// The selection, the allow list and the mode, on disk beside the app's other
/// settings.
class SharedPrefsSoloSelectionStore implements SoloSelectionStore {
  const SharedPrefsSoloSelectionStore(this._prefs);

  final SharedPreferences _prefs;

  static const String selectionKey = 'syspulse_solo_selection_v1';
  static const String allowListKey = 'syspulse_solo_allow_v1';
  static const String modeKey = 'syspulse_solo_mode_v1';

  /// The running session, so a restart can still put things back.
  static const String sessionActiveKey = 'syspulse_solo_active_v1';
  static const String sessionFrozenKey = 'syspulse_solo_frozen_v1';
  static const String sessionClosedKey = 'syspulse_solo_closed_v1';
  static const String sessionStartedKey = 'syspulse_solo_started_v1';

  @override
  Future<SoloSelection> load() async {
    return SoloSelection(
      selected:
          (_prefs.getStringList(selectionKey) ?? const <String>[]).toSet(),
      allowList:
          (_prefs.getStringList(allowListKey) ?? const <String>[]).toSet(),
      mode: SoloMode.fromName(_prefs.getString(modeKey)),
    );
  }

  @override
  Future<void> save(SoloSelection selection) async {
    await _prefs.setStringList(
      selectionKey,
      selection.selected.toList()..sort(),
    );
    await _prefs.setStringList(
      allowListKey,
      selection.allowList.toList()..sort(),
    );
    await _prefs.setString(modeKey, selection.mode.name);
  }

  @override
  Future<SoloSession?> loadSession() async {
    if (!(_prefs.getBool(sessionActiveKey) ?? false)) return null;
    final String? started = _prefs.getString(sessionStartedKey);
    return SoloSession(
      frozen: (_prefs.getStringList(sessionFrozenKey) ?? const <String>[])
          .toSet(),
      closed: (_prefs.getStringList(sessionClosedKey) ?? const <String>[])
          .toSet(),
      isActive: true,
      startedAt: started == null ? null : DateTime.tryParse(started),
    );
  }

  @override
  Future<void> saveSession(SoloSession session) async {
    if (!session.isActive) {
      await _prefs.remove(sessionActiveKey);
      await _prefs.remove(sessionFrozenKey);
      await _prefs.remove(sessionClosedKey);
      await _prefs.remove(sessionStartedKey);
      return;
    }
    await _prefs.setBool(sessionActiveKey, true);
    await _prefs.setStringList(
      sessionFrozenKey,
      session.frozen.toList()..sort(),
    );
    await _prefs.setStringList(
      sessionClosedKey,
      session.closed.toList()..sort(),
    );
    final DateTime? startedAt = session.startedAt;
    if (startedAt == null) {
      await _prefs.remove(sessionStartedKey);
    } else {
      await _prefs.setString(sessionStartedKey, startedAt.toIso8601String());
    }
  }
}
