import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/app_version.dart';
import '../../domain/entities/release_info.dart';
import '../../domain/repositories/release_diagnostics.dart';
import '../../domain/repositories/release_repository.dart';
import '../../domain/repositories/update_launcher.dart';
import '../../domain/repositories/update_preferences_store.dart';
import 'update_state.dart';

/// Runs the update check and owns the three answers to the dialog.
///
/// Nothing installs from here: "Download" hands the asset URL to Windows, and
/// a check that fails leaves no trace the user can see.
class UpdateCubit extends Cubit<UpdateState> {
  UpdateCubit({
    required this.releases,
    required this.preferences,
    required this.launcher,
    required this.currentVersion,
    required this.now,
    this.startupDelay = const Duration(seconds: 3),
    this.checkInterval = const Duration(hours: 1),
    this.snoozeLength = const Duration(days: 7),
  }) : super(const UpdateState());

  final ReleaseRepository releases;
  final UpdatePreferencesStore preferences;
  final UpdateLauncher launcher;

  /// The version this build was stamped with, `+build` included.
  final String currentVersion;

  /// The only clock the updater reads; tests move it by hand.
  final DateTime Function() now;

  /// The window is shown first and asked second.
  final Duration startupDelay;

  /// The shortest gap between two automatic checks. GitHub allows 60 anonymous
  /// requests an hour for a whole building, so one check an hour is the floor:
  /// a release is noticed within the hour, and the limit is never in reach.
  final Duration checkInterval;

  /// How long "Later" keeps the dialog away.
  final Duration snoozeLength;

  /// The launch check: every launch waits out [startupDelay] and then asks,
  /// unless a check already ran inside [checkInterval].
  Future<void> checkOnStartup() async {
    await Future<void>.delayed(startupDelay);
    if (isClosed) return;
    await checkIfDue();
  }

  /// A check the timer asked for. The gate, not the launch, decides here, so a
  /// long-running app notices a release within the hour.
  Future<void> checkIfDue() async {
    if (isClosed) return;
    final DateTime at = now();
    final DateTime? lastCheck = await preferences.lastCheckAt();
    if (!_gateOpen(lastCheck: lastCheck, at: at)) return;
    if (isClosed) return;
    final DateTime? snooze = await preferences.snoozeUntil();
    if (snooze != null && snooze.isAfter(at)) return;
    await check();
  }

  /// Starts the hourly check. Called once by the host; a second call keeps the
  /// first timer, so two checks can never run side by side.
  void startPeriodicChecks() {
    if (_periodic != null) return;
    _periodic = Timer.periodic(checkInterval, (_) => unawaited(checkIfDue()));
  }

  Timer? _periodic;

  @override
  Future<void> close() {
    _periodic?.cancel();
    _periodic = null;
    return super.close();
  }

  /// A check the user asked for. Same path as the startup check, minus the
  /// gates, and it always leaves a result behind for the screen to report.
  Future<void> checkNow() => check();

  /// One check, no gate: what "Check for updates" calls, and what the gate
  /// above lets through. A check already in flight is never stacked on.
  Future<void> check() async {
    if (state.status == UpdateStatus.checking) return;
    final AppVersion? running = AppVersion.tryParse(currentVersion);
    if (running == null) {
      // A build nobody can name cannot be compared, so nothing is asked.
      emit(state.copyWith(status: UpdateStatus.idle, clearRelease: true));
      return;
    }

    emit(
      state.copyWith(
        status: UpdateStatus.checking,
        clearRelease: true,
        outcome: UpdateOutcome.none,
        failureReason: null,
        runningVersion: running.toString(),
      ),
    );
    final DateTime at = now();
    ReleaseInfo? release;
    try {
      release = await releases.fetchLatestRelease();
    } catch (_) {
      release = null;
    }
    // The attempt is remembered even when it failed, so a bad network does not
    // turn into a request on every single launch.
    await preferences.saveLastCheckAt(at);
    final Set<String> skipped = await preferences.skippedVersions();
    if (isClosed) return;

    final ReleaseInfo? offered = _offerable(release, running, skipped);
    emit(
      UpdateState(
        status:
            offered == null ? UpdateStatus.idle : UpdateStatus.updateAvailable,
        release: offered,
        snoozedUntil: state.snoozedUntil,
        outcome: _outcomeOf(release, offered),
        failureReason: release == null ? _failureReason() : null,
        runningVersion: running.toString(),
      ),
    );
  }

  /// "Download": hands the installer asset to the browser, then closes.
  Future<void> openDownload() async {
    final ReleaseInfo? release = state.release;
    final String? url = release?.downloadUrl;
    if (url == null || url.trim().isEmpty) return;
    final bool opened = await launcher.open(url);
    if (isClosed || !opened) return;
    emit(state.copyWith(status: UpdateStatus.dismissed));
  }

  /// "Later": silence the whole check for [snoozeLength].
  Future<void> snooze() async {
    final DateTime until = now().add(snoozeLength);
    await preferences.saveSnoozeUntil(until);
    if (isClosed) return;
    emit(state.copyWith(status: UpdateStatus.dismissed, snoozedUntil: until));
  }

  /// "Skip this version": never ask about it again, still ask about a newer one.
  Future<void> skipVersion() async {
    final AppVersion? version = state.release?.version;
    if (version != null) await preferences.skipVersion(version.toString());
    if (isClosed) return;
    emit(state.copyWith(status: UpdateStatus.dismissed));
  }

  /// Closing the dialog remembers nothing, so the offer returns next launch.
  void closeDialog() => emit(state.copyWith(status: UpdateStatus.dismissed));

  UpdateOutcome _outcomeOf(ReleaseInfo? release, ReleaseInfo? offered) {
    if (offered != null) return UpdateOutcome.available;
    if (release == null) return UpdateOutcome.failed;
    return UpdateOutcome.upToDate;
  }

  /// The repository's own reason when it has one, and an honest general answer
  /// when it does not: "no answer" is not the same claim as "no update".
  String? _failureReason() {
    final ReleaseRepository repository = releases;
    if (repository is ReleaseDiagnostics) {
      return (repository as ReleaseDiagnostics).lastFailureReason;
    }
    return null;
  }

  bool _gateOpen({required DateTime? lastCheck, required DateTime at}) {
    if (lastCheck == null) return true;
    final Duration elapsed = at.difference(lastCheck);
    // A clock that moved backwards counts as due, so a time-zone correction
    // cannot freeze the check for a day.
    if (elapsed.isNegative) return true;
    return elapsed >= checkInterval;
  }

  /// The release worth a dialog, or null for everything that must stay quiet.
  ReleaseInfo? _offerable(
    ReleaseInfo? release,
    AppVersion running,
    Set<String> skipped,
  ) {
    if (release == null) return null;
    final AppVersion? offered = release.version;
    if (offered == null) return null;
    if (release.isPrerelease || offered.isPrerelease) return null;
    if (!offered.isNewerThan(running)) return null;
    if (skipped.contains(offered.toString())) return null;
    return release;
  }
}
