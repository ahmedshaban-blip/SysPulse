import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/update_action_outcome.dart';
import '../../domain/entities/windows_update_level.dart';
import '../../domain/entities/windows_update_record.dart';
import '../../domain/repositories/windows_update_registry_control.dart';
import '../../domain/repositories/windows_update_service_control.dart';
import '../../domain/repositories/windows_update_key_backup.dart';
import '../../domain/repositories/windows_update_system_writer.dart';
import '../../domain/repositories/windows_update_store.dart';
import '../../../../core/l10n/l10n_fill.dart';
import '../../domain/update_date_format.dart';
import '../l10n/windows_update_strings.dart';
import '../l10n/windows_update_strings_en.dart';
import '../../domain/windows_update_applier.dart';
import 'windows_update_state.dart';

/// Two levels, one undo. Pause uses Windows' own pause value and touches no
/// service; Disable turns the five services off and records how each one was
/// found, so Restore can put it back exactly.
class WindowsUpdateCubit extends Cubit<WindowsUpdateState> {
  WindowsUpdateCubit({
    required WindowsUpdateStore store,
    required WindowsUpdateServiceControl services,
    required bool Function() isElevated,
    DateTime Function()? now,
    this.strings = englishWindowsUpdateStrings,
    WindowsUpdateRegistryControl? registry,
    WindowsUpdateSystemWriter? system,
    WindowsUpdateKeyBackup? backup,
  })  : _store = store,
        _isElevated = isElevated,
        _now = now ?? DateTime.now,
        _applier = WindowsUpdateApplier(services, registry, system, backup),
        super(const WindowsUpdateState());

  final WindowsUpdateStore _store;
  final bool Function() _isElevated;
  final DateTime Function() _now;
  final WindowsUpdateApplier _applier;

  /// The words the cubit composes its status lines from. The view sets the
  /// language; the default keeps the tests' English assertions.
  WindowsUpdateStrings strings;

  void setStrings(WindowsUpdateStrings next) => strings = next;

  String get adminNeeded => strings.adminNeeded;

  /// Reads the record and states the level it implies.
  Future<void> load() async {
    emit(_view(await _store.load()));
  }

  Future<void> setWeeks(int weeks) async {
    emit(state.copyWith(weeks: weeks.clamp(1, 5)));
  }

  /// One to five weeks, clamped. No service is touched at this level.
  Future<void> pauseForWeeks(int weeks) async {
    if (!_isElevated()) {
      emit(state.copyWith(errorMessage: adminNeeded, clearStatus: true));
      return;
    }
    final WindowsUpdateRecord record = await _store.load();
    final DateTime until = _now().add(Duration(days: 7 * weeks.clamp(1, 5)));
    await _store.save(
      WindowsUpdateRecord(
        pausedUntil: until,
        disabledSince: record.disabledSince,
        originals: record.originals,
      ),
    );
    emit(
      _view(
        await _store.load(),
        status: fillTemplate(strings.pausedStatus, <String, String>{
          'date': formatUpdateDate(until),
        }),
        action: UpdateActionKind.pause,
        outcome: UpdateOutcome.success,
      ),
    );
  }

  /// Turns all five off, keeping the first record of how each one looked.
  Future<void> disableServices() async {
    if (!_isElevated()) {
      emit(state.copyWith(errorMessage: adminNeeded, clearStatus: true));
      return;
    }
    final WindowsUpdateRecord record = await _store.load();
    final DisableOutcome outcome = await _applier.disable(record.originals);
    final List<String> refused = outcome.refused;
    final List<String> stillEnabled = outcome.stillEnabled;
    final Map<String, String> errors = outcome.errors;
    final List<String> backups = outcome.backups.values.toList();
    final int changed = outcome.originals.length - stillEnabled.length;
    await _store.save(
      WindowsUpdateRecord(
        pausedUntil: record.pausedUntil,
        disabledSince: _now(),
        originals: outcome.originals,
      ),
    );
    emit(
      _view(
        await _store.load(),
        // The card never claims a full disable that did not happen.
        status: stillEnabled.isEmpty
            ? strings.disabledStatus
            : fillTemplate(strings.partialStatus, <String, String>{
                'changed': '$changed',
                'total': '${outcome.originals.length}',
                'names': stillEnabled.join(', '),
              }),
        stillEnabled: stillEnabled,
        action: UpdateActionKind.disable,
        outcome: changed == 0
            ? UpdateOutcome.failure
            : (stillEnabled.isEmpty
                ? UpdateOutcome.success
                : UpdateOutcome.partial),
        error: refused.isEmpty ? null : _refusedLine(refused, errors),
        backups: backups,
      ),
    );
  }

  /// Puts every recorded service back and clears the pause.
  Future<void> restore() async {
    final WindowsUpdateRecord record = await _store.load();
    if (!record.hasAnything) {
      emit(
        state.copyWith(
          statusMessage: strings.nothingToRestore,
          clearError: true,
        ),
      );
      return;
    }
    if (record.originals.isNotEmpty && !_isElevated()) {
      emit(state.copyWith(errorMessage: adminNeeded, clearStatus: true));
      return;
    }
    final RestoreOutcome outcome = await _applier.restore(record.originals);
    final List<String> refused = outcome.refused;
    final Map<String, String> errors = outcome.errors;
    // Restore undoes the level it can: the services go back, and a pause that
    // was set underneath them stays set. A pause on its own is the level, so
    // restoring it clears it.
    await _store.save(
      WindowsUpdateRecord(
        pausedUntil: record.originals.isEmpty ? null : record.pausedUntil,
      ),
    );
    emit(
      _view(
        await _store.load(),
        status: strings.restoredStatus,
        action: UpdateActionKind.restore,
        outcome:
            refused.isEmpty ? UpdateOutcome.success : UpdateOutcome.failure,
        error: refused.isEmpty ? null : _refusedLine(refused, errors),
      ),
    );
  }

  /// Names the services Windows refused and says why, with the Win32 code, so
  /// the reason is a fact the app read rather than a guess.
  String _refusedLine(List<String> refused, Map<String, String> errors) {
    final String names = fillTemplate(strings.refused, <String, String>{
      'names': refused.join(', '),
    });
    final List<String> reasons = <String>[
      for (final String name in refused)
        if (errors[name] != null) '$name: ${errors[name]}',
    ];
    return reasons.isEmpty ? names : '$names ${reasons.join('; ')}.';
  }

  WindowsUpdateState _view(
    WindowsUpdateRecord record, {
    String? status,
    String? error,
    List<String>? stillEnabled,
    List<String>? backups,
    UpdateActionKind? action,
    UpdateOutcome? outcome,
  }) {
    final DateTime now = _now();
    final DateTime? paused = record.pausedUntil;
    final bool isPaused = paused != null && paused.isAfter(now);
    final List<String> remaining = stillEnabled ?? state.stillEnabled;
    final bool partial = record.disabledSince != null && remaining.isNotEmpty;
    final WindowsUpdateLevel level = record.disabledSince == null
        ? (isPaused ? WindowsUpdateLevel.paused : WindowsUpdateLevel.active)
        : (partial
            ? WindowsUpdateLevel.servicesPartiallyDisabled
            : WindowsUpdateLevel.servicesDisabled);
    return state.copyWith(
      level: level,
      pausedUntil: isPaused ? paused : null,
      disabledSince: record.disabledSince,
      isElevated: _isElevated(),
      statusMessage: status,
      errorMessage: error,
      clearStatus: status == null,
      clearError: error == null,
      stillEnabled: stillEnabled,
      lastAction: action,
      lastOutcome: outcome,
      keyBackups: backups,
      clearPaused: !isPaused,
      clearDisabled: record.disabledSince == null,
    );
  }
}
