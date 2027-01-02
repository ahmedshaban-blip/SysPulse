import 'dart:async';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/app_version.dart';
import '../../domain/entities/download_progress.dart';
import '../../domain/entities/release_info.dart';
import '../../domain/repositories/release_diagnostics.dart';
import '../../domain/repositories/release_repository.dart';
import '../../domain/repositories/update_downloader.dart';
import '../../domain/repositories/update_launcher.dart';
import '../../domain/repositories/update_preferences_store.dart';
import '../../domain/services/asset_digest.dart';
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
    this.downloader,
    required this.now,
    this.startupDelay = Duration.zero,
    this.checkInterval = const Duration(minutes: 1),
    this.jitter,
    this.snoozeLength = const Duration(days: 7),
  }) : super(const UpdateState());

  final ReleaseRepository releases;
  final UpdatePreferencesStore preferences;
  final UpdateLauncher launcher;

  /// Null when this build cannot download for itself, in which case the
  /// browser stays the way the update reaches the user.
  final UpdateDownloader? downloader;

  /// The version this build was stamped with, `+build` included.
  final String currentVersion;

  /// The only clock the updater reads; tests move it by hand.
  final DateTime Function() now;

  /// The window is shown first and asked second. Zero by default: the launch
  /// check is the point of the launch, and it no longer waits.
  final Duration startupDelay;

  /// The gap between two automatic checks. The static feed is a file on a CDN,
  /// not the API, so a minute is affordable: a release is noticed within a
  /// minute of the workflow publishing it.
  final Duration checkInterval;

  /// Added to each automatic interval so machines that started together do not
  /// all ask in the same second. Null in tests, where time is moved by hand.
  final Duration Function()? jitter;

  /// How long "Later" keeps the dialog away.
  final Duration snoozeLength;

  /// The launch check: every launch asks, after [startupDelay] (zero by
  /// default). The last check is deliberately not consulted here: opening the
  /// app is the user asking, so a launch always looks. Snooze still holds, and
  /// a version the user skipped is still skipped.
  Future<void> checkOnStartup() async {
    if (startupDelay > Duration.zero) {
      await Future<void>.delayed(startupDelay);
    }
    if (isClosed) return;
    final DateTime at = now();
    final DateTime? snooze = await preferences.snoozeUntil();
    if (isClosed) return;
    if (snooze != null && snooze.isAfter(at)) return;
    await check();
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

  /// Starts the recurring check. Called once by the host; a second call keeps
  /// the first timer, so two checks can never run side by side.
  void startPeriodicChecks() {
    if (_periodic != null) return;
    _scheduleNextCheck();
  }

  /// One tick, then the next: a timer that reschedules itself so each interval
  /// can carry its own jitter.
  void _scheduleNextCheck() {
    final Duration wait = checkInterval + (jitter?.call() ?? Duration.zero);
    _periodic = Timer(wait, () {
      unawaited(checkIfDue());
      if (!isClosed) _scheduleNextCheck();
    });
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

  bool _cancelled = false;

  /// "Download": fetches the installer here, checks it, then starts it.
  ///
  /// Anything this build cannot do for itself falls back to the browser, so a
  /// missing downloader or address never leaves the dialog dead.
  Future<void> downloadAndInstall() async {
    final ReleaseInfo? release = state.release;
    final UpdateDownloader? source = downloader;
    if (release == null || !release.hasDownload || source == null) {
      await openDownload();
      return;
    }
    _cancelled = false;
    _emit(state.copyWith(
      phase: DownloadPhase.downloading,
      downloadFailure: DownloadFailure.none,
      clearProgress: true,
    ));

    try {
      final File file = await source.download(
        release.downloadUrl!,
        onProgress: (DownloadProgress progress) {
          if (!isClosed) _emit(state.copyWith(progress: progress));
        },
        isCancelled: () => _cancelled,
      );
      if (isClosed) return;

      _emit(state.copyWith(phase: DownloadPhase.verifying));
      final int size = await file.length();
      final bool sizeOk =
          release.assetSize == null || size == release.assetSize;
      final bool digestOk =
          AssetDigest.matches(release.assetDigest, await source.sha256Of(file));
      if (!sizeOk || !digestOk) {
        await _discard(file);
        _emit(state.copyWith(
          phase: DownloadPhase.failed,
          downloadFailure:
              sizeOk ? DownloadFailure.digest : DownloadFailure.size,
        ));
        return;
      }

      _emit(state.copyWith(phase: DownloadPhase.installing));
      final bool started = await launcher.runInstaller(file.path);
      if (!started) {
        _emit(state.copyWith(
          phase: DownloadPhase.failed,
          downloadFailure: DownloadFailure.launch,
        ));
      }
    } on DownloadCancelled {
      if (!isClosed) _emit(state.copyWith(phase: DownloadPhase.cancelled));
    } on Object {
      if (!isClosed) {
        _emit(state.copyWith(
          phase: DownloadPhase.failed,
          downloadFailure: DownloadFailure.download,
        ));
      }
    }
  }

  /// Stops a download in flight; the partial file goes with it.
  void cancelDownload() => _cancelled = true;

  Future<void> _discard(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } on Object {
      // A leftover temp file is not worth failing the update over.
    }
  }

  void _emit(UpdateState next) {
    if (!isClosed) emit(next);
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
