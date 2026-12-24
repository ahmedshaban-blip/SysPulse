import 'package:shared_preferences/shared_preferences.dart';

import '../domain/entities/solo_mode.dart';
import '../domain/entities/solo_selection.dart';
import '../domain/repositories/solo_selection_store.dart';

/// The selection, the allow list and the mode, on disk beside the app's other
/// settings.
class SharedPrefsSoloSelectionStore implements SoloSelectionStore {
  const SharedPrefsSoloSelectionStore(this._prefs);

  final SharedPreferences _prefs;

  static const String selectionKey = 'syspulse_solo_selection_v1';
  static const String allowListKey = 'syspulse_solo_allow_v1';
  static const String modeKey = 'syspulse_solo_mode_v1';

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
}
