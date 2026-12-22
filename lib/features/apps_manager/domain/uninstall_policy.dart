import 'entities/installed_app.dart';

/// The one place that decides whether a removal may run.
///
/// It is deliberately a pure function so the rule can be tested without
/// Windows, and so both the cubit and the repository answer to the same logic.
bool mayRemove(InstalledApp app, {required bool restorePointVerified}) {
  if (!app.canRemove) return false;
  if (app.needsTypedConfirmation && !restorePointVerified) return false;
  return true;
}
