import '../entities/solo_selection.dart';
import '../entities/solo_session.dart';

/// What the user picked, kept between launches.
abstract class SoloSelectionStore {
  Future<SoloSelection> load();

  Future<void> save(SoloSelection selection);

  /// The session that was running when SysPulse last closed. Null when none
  /// was: without this, a restart leaves apps suspended with nothing in the
  /// app pointing at them.
  Future<SoloSession?> loadSession();

  Future<void> saveSession(SoloSession session);
}
