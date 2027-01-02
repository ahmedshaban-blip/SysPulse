import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/app_language.dart';
import '../../domain/entities/maintenance_interval.dart';
import '../../domain/entities/network_metric_mode.dart';
import '../../domain/entities/settings_snapshot.dart';
import '../../domain/entities/widget_layer_mode.dart';
import '../../domain/entities/widget_metric.dart';
import '../../domain/repositories/log_archive.dart';
import '../../domain/repositories/settings_store.dart';
import '../../domain/entities/startup_status.dart';
import '../../domain/repositories/startup_registration.dart';
import '../../domain/services/settings_document_decoder.dart';
import '../../domain/services/settings_document_encoder.dart';
import '../../../../core/l10n/l10n_fill.dart';
import '../../domain/services/settings_limits.dart';
import '../l10n/settings_strings.dart';
import '../l10n/settings_strings_en.dart';
import 'settings_state.dart';

part 'settings_cubit_monitoring.dart';
part 'settings_cubit_notifications.dart';
part 'settings_cubit_maintenance.dart';
part 'settings_cubit_safety.dart';
part 'settings_cubit_transfer.dart';

/// The settings screen's one source of truth: it reads what is on disk, writes
/// back only what the user changes, and keeps the screen honest about Windows.
class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit({
    required this.store,
    required this.startup,
    required this.logs,
    this.logPath = '',
    this.strings = englishStrings,
  }) : super(const SettingsState());

  final SettingsStore store;
  final StartupRegistration startup;
  final LogArchive logs;

  /// Where the log files live. Passed in so the screen never hard-codes a path.
  final String logPath;

  /// The words its messages are built from; the page sets the language.
  SettingsStrings strings;

  void setStrings(SettingsStrings next) => strings = next;

  /// Told when the Focus Mode trim is switched here, so FocusModeCubit keeps
  /// the value it acts on in step with the screen. Wired in the container.
  void Function(bool value)? onPurgeRamOnFocusModeStartChanged;

  /// Reads the stored settings and the real Run entry. Writes nothing, so a
  /// fresh install stays a fresh install until the user changes something.
  Future<void> load() async {
    final SettingsSnapshot stored = await store.load();
    final bool launchesWithWindows = await startup.isEnabled();
    if (isClosed) return;
    emit(
      SettingsState(
        snapshot: stored.copyWith(
          general: stored.general.copyWith(
            launchWithWindows: launchesWithWindows,
          ),
        ),
        isLoaded: true,
        logPath: logPath,
      ),
    );
  }

  /// What Windows will really do at sign-in, read from the task itself.
  Future<StartupStatus> startupStatus() => startup.status();

  /// Windows' own words about a failed write, or null when the last one worked.
  String? get lastStartupFailure => startup.lastFailure;

  /// Recreates the entry pointing at this build. Returns true when Windows took
  /// it and the entry now runs this executable.
  Future<bool> repairStartup() async {
    final bool accepted = await startup.setEnabled(true);
    if (isClosed) return false;
    if (!accepted) return false;
    final StartupStatus after = await startup.status();
    if (isClosed) return false;
    return after.pointsAtThisBuild;
  }

  /// Start with Windows goes through the logon task, and the switch follows
  /// what Windows actually did rather than what was asked for.
  Future<void> setLaunchWithWindows(bool value) async {
    final bool accepted = await startup.setEnabled(value);
    if (isClosed) return;
    if (!accepted) {
      final bool stillEnabled = await startup.isEnabled();
      if (isClosed) return;
      emit(
        state.copyWith(
          snapshot: state.snapshot.copyWith(
            general: state.general.copyWith(
              launchWithWindows: stillEnabled,
            ),
          ),
          statusMessage: strings.startupFailed,
        ),
      );
      return;
    }
    await _apply(
      state.snapshot.copyWith(
        general: state.general.copyWith(launchWithWindows: value),
      ),
      message: value ? strings.startupOn : strings.startupOff,
    );
  }

  Future<void> setStartMinimized(bool value) => _apply(
        state.snapshot.copyWith(
          general: state.general.copyWith(startMinimized: value),
        ),
        message: value ? strings.minimizedOn : strings.minimizedOff,
      );

  Future<void> setSingleInstance(bool value) => _apply(
        state.snapshot.copyWith(
          general: state.general.copyWith(singleInstance: value),
        ),
      );

  Future<void> setCheckForUpdates(bool value) => _apply(
        state.snapshot.copyWith(
          general: state.general.copyWith(checkForUpdates: value),
        ),
      );

  Future<void> setLanguage(AppLanguage language) => _apply(
        state.snapshot.copyWith(
          general: state.general.copyWith(language: language),
        ),
      );

  Future<void> setThemeMode(ThemeMode mode) => _apply(
        state.snapshot.copyWith(
          general: state.general.copyWith(themeMode: mode),
        ),
      );

  /// Emits the new snapshot, then writes it. The screen never waits for the
  /// disk to agree before it shows the change.
  Future<void> _apply(SettingsSnapshot next, {String? message}) async {
    emit(
      state.copyWith(
        snapshot: next,
        statusMessage: message,
        clearStatus: message == null,
      ),
    );
    await store.save(next);
  }

  /// Says something without changing a setting.
  void _say(String message) => emit(state.copyWith(statusMessage: message));

  /// The same line, and the path the screen offers to copy or reveal.
  void _sayWithPath(String message, String path) => emit(
        state.copyWith(statusMessage: message, exportedLogPath: path),
      );

  /// Shows an exported document on the screen, with the line that explains it.
  void _showDocument(String document, String message) => emit(
        state.copyWith(exportedDocument: document, statusMessage: message),
      );
}
