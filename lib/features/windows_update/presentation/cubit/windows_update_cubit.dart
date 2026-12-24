import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/windows_update_level.dart';
import '../../domain/entities/windows_update_record.dart';
import '../../domain/repositories/windows_update_service_control.dart';
import '../../domain/repositories/windows_update_store.dart';
import '../../domain/update_date_format.dart';
import '../widgets/windows_update_copy.dart';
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
  })  : _store = store,
        _isElevated = isElevated,
        _now = now ?? DateTime.now,
        _applier = WindowsUpdateApplier(services),
        super(const WindowsUpdateState());

  final WindowsUpdateStore _store;
  final bool Function() _isElevated;
  final DateTime Function() _now;
  final WindowsUpdateApplier _applier;

  static const String adminNeeded =
      'Administrator permission is required to change Windows Update.';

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
        status: 'Windows Update is paused until ${formatUpdateDate(until)}.',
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
        status: 'Windows Update services are disabled.',
        error: refused.isEmpty ? null : refusedMessage(refused),
      ),
    );
  }

  /// Puts every recorded service back and clears the pause.
  Future<void> restore() async {
    final WindowsUpdateRecord record = await _store.load();
    if (!record.hasAnything) {
      emit(
        state.copyWith(
          statusMessage: 'There is nothing to restore.',
          clearError: true,
        ),
      );
      return;
    }
    if (record.originals.isNotEmpty && !_isElevated()) {
      emit(state.copyWith(errorMessage: adminNeeded, clearStatus: true));
      return;
    }
    final List<String> refused = await _applier.restore(record.originals);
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
        status: 'Everything restored: services are back as they were.',
        error: refused.isEmpty ? null : refusedMessage(refused),
      ),
    );
  }

  WindowsUpdateState _view(
    WindowsUpdateRecord record, {
    String? status,
    String? error,
  }) {
    final DateTime now = _now();
    final DateTime? paused = record.pausedUntil;
    final bool isPaused = paused != null && paused.isAfter(now);
    final WindowsUpdateLevel level = record.disabledSince != null
        ? WindowsUpdateLevel.servicesDisabled
        : (isPaused ? WindowsUpdateLevel.paused : WindowsUpdateLevel.active);
    return state.copyWith(
      level: level,
      pausedUntil: isPaused ? paused : null,
      disabledSince: record.disabledSince,
      isElevated: _isElevated(),
      statusMessage: status,
      errorMessage: error,
      clearStatus: status == null,
      clearError: error == null,
      clearPaused: !isPaused,
      clearDisabled: record.disabledSince == null,
    );
  }
}
