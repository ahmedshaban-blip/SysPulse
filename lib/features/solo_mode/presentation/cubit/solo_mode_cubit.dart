import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/solo_mode.dart';
import '../../domain/entities/solo_process.dart';
import '../../domain/entities/solo_selection.dart';
import '../../domain/entities/solo_session.dart';
import '../../domain/entities/solo_skip.dart';
import '../../domain/repositories/solo_process_controller.dart';
import '../../domain/repositories/solo_selection_store.dart';
import '../../domain/solo_planner.dart';
import '../../domain/solo_protection_catalog.dart';
import '../../../../core/l10n/l10n_fill.dart';
import '../l10n/solo_mode_strings.dart';
import '../l10n/solo_mode_strings_en.dart';
import 'solo_mode_copy.dart';
import 'solo_mode_state.dart';

part 'solo_mode_cubit_session.dart';

/// Runs Solo Mode: what the user picked, what happened, and one control that
/// puts everything back.
class SoloModeCubit extends Cubit<SoloModeState> {
  SoloModeCubit({
    required this.controller,
    required this.store,
    this.planner = const SoloPlanner(),
    this.strings = englishSoloModeStrings,
  }) : super(const SoloModeState());

  final SoloProcessController controller;
  final SoloSelectionStore store;
  final SoloPlanner planner;

  /// The words this cubit composes its status lines from. The view sets the
  /// language before load(); the default keeps the tests' English assertions.
  SoloModeStrings strings;

  void setStrings(SoloModeStrings next) => strings = next;

  /// Reads the saved selection and the running machine.
  /// The session part file cannot reach `emit` directly, so it goes through
  /// here.
  void emitState(SoloModeState next) => emit(next);

  Future<void> load() async {
    final SoloSelection saved = await store.load();
    final SoloSession? running = await store.loadSession();
    emit(
      state.copyWith(
        session: SoloSession(
          mode: saved.mode,
          selected: saved.selected,
          allowList: saved.allowList,
          // A session that was running when SysPulse last closed comes back
          // with its frozen list, so Restore is still there to be pressed.
          frozen: running?.frozen ?? const <String>{},
          closed: running?.closed ?? const <String>{},
          isActive: running?.isActive ?? false,
          startedAt: running?.startedAt,
        ),
      ),
    );
    await refresh();
  }

  /// Re-reads the running processes and rebuilds the rows.
  Future<void> refresh() async {
    final List<SoloProcess> running = await controller.runningProcesses();
    if (isClosed) return;
    emit(
      state.copyWith(groups: groupsFrom(running, state.session)),
    );
  }

  Future<void> toggleSelection(String executableName) async {
    final String name = SoloProtectionCatalog.normalize(executableName);
    if (name.isEmpty) return;
    final Set<String> selected = <String>{...state.session.selected};
    if (!selected.remove(name)) selected.add(name);
    await _applySelection(state.session.copyWith(selected: selected));
  }

  Future<void> addExecutable(String executableName) async {
    final String name = SoloProtectionCatalog.normalize(executableName);
    if (name.isEmpty) return;
    await _applySelection(
      state.session.copyWith(
        selected: <String>{...state.session.selected, name},
      ),
    );
  }

  Future<void> removeExecutable(String executableName) async {
    final String name = SoloProtectionCatalog.normalize(executableName);
    await _applySelection(
      state.session.copyWith(
        selected: <String>{...state.session.selected}..remove(name),
      ),
    );
  }

  Future<void> addToAllowList(String executableName) async {
    final String name = SoloProtectionCatalog.normalize(executableName);
    if (name.isEmpty) return;
    await _applySelection(
      state.session.copyWith(
        allowList: <String>{...state.session.allowList, name},
      ),
    );
  }

  Future<void> removeFromAllowList(String executableName) async {
    final String name = SoloProtectionCatalog.normalize(executableName);
    await _applySelection(
      state.session.copyWith(
        allowList: <String>{...state.session.allowList}..remove(name),
      ),
    );
  }

  Future<void> setMode(SoloMode mode) =>
      _applySelection(state.session.copyWith(mode: mode));

  Future<void> _applySelection(SoloSession next) async {
    emit(state.copyWith(session: next));
    await store.save(
      SoloSelection(
        selected: next.selected,
        allowList: next.allowList,
        mode: next.mode,
      ),
    );
    await refresh();
  }
}
