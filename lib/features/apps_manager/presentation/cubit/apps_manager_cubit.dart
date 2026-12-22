import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/installed_app.dart';
import '../../domain/entities/leftover_item.dart';
import '../../domain/entities/uninstall_result.dart';
import '../../domain/repositories/installed_apps_repository.dart';
import 'apps_action_messages.dart';
import 'apps_manager_state.dart';

class AppsManagerCubit extends Cubit<AppsManagerState> {
  AppsManagerCubit({required InstalledAppsRepository repository})
      : _repository = repository,
        super(AppsManagerState(isElevated: repository.isElevated()));

  final InstalledAppsRepository _repository;

  /// Reads every installed app. Windows Update entries are dropped here: they
  /// are not apps, and nothing on this screen can remove them.
  Future<void> load({bool silent = false}) async {
    if (state.isLoading) return;
    if (!silent) {
      emit(
        state.copyWith(
          isLoading: true,
          isElevated: _repository.isElevated(),
          clearMessages: true,
        ),
      );
    }
    try {
      final List<InstalledApp> apps = await _repository.listApps();
      if (isClosed) return;
      emit(
        state.copyWith(
          isLoading: false,
          apps: apps.where((InstalledApp a) => a.kind != AppKind.update).toList(),
          isElevated: _repository.isElevated(),
          lastLoadedAt: DateTime.now(),
        ),
      );
    } catch (error) {
      if (isClosed) return;
      emit(
        state.copyWith(
          isLoading: false,
          loadError: 'Could not read the installed apps. $error',
        ),
      );
    }
  }

  void setSearchQuery(String query) =>
      emit(state.copyWith(searchQuery: query, clearMessages: true));

  void setFilter(AppsFilter filter) =>
      emit(state.copyWith(filter: filter, clearMessages: true));

  void dismissFeedback() => emit(state.copyWith(clearMessages: true));

  Future<void> requestElevation() async {
    final bool accepted = await _repository.requestElevation();
    if (isClosed) return;
    emit(
      state.copyWith(
        isElevated: _repository.isElevated(),
        errorMessage: accepted
            ? null
            : 'UAC elevation was cancelled, so system changes stay locked.',
        clearMessages: accepted,
      ),
    );
  }

  /// Removes one app and reports exactly what the uninstaller did.
  Future<UninstallResult?> uninstall(
    InstalledApp app, {
    required bool allUsers,
    bool quiet = true,
    bool createRestorePoint = false,
  }) async {
    if (state.isActing) return null;
    if (!app.canRemove) {
      emit(state.copyWith(errorMessage: AppsActionMessages.blocked(app)));
      return null;
    }
    emit(
      state.copyWith(isActing: true, busyAppId: app.id, clearMessages: true),
    );
    if (createRestorePoint) {
      final bool created = await _repository.createRestorePoint(
        'SysPulse: removing ${app.displayName}',
      );
      if (isClosed) return null;
      if (!created) {
        emit(
          state.copyWith(
            isActing: false,
            clearBusy: true,
            errorMessage: 'The restore point could not be created, so nothing was '
                'removed. Turn on System Protection or untick that option.',
          ),
        );
        return null;
      }
    }
    final UninstallResult result = await _repository.uninstall(
      app,
      allUsers: allUsers,
      quiet: quiet,
    );
    if (isClosed) return result;
    final bool ok = AppsActionMessages.isSuccess(result);
    emit(
      state.copyWith(
        isActing: false,
        clearBusy: true,
        statusMessage: ok ? AppsActionMessages.message(result, app) : null,
        errorMessage: ok ? null : AppsActionMessages.message(result, app),
      ),
    );
    if (ok) await load(silent: true);
    return result;
  }

  Future<List<LeftoverItem>> findLeftovers(InstalledApp app) =>
      _repository.findLeftovers(app);

  Future<void> deleteLeftovers(
    List<LeftoverItem> items, {
    required InstalledApp app,
  }) async {
    if (items.isEmpty) return;
    emit(state.copyWith(isActing: true, busyAppId: app.id, clearMessages: true));
    final List<String> removed = await _repository.deleteLeftovers(items);
    if (isClosed) return;
    emit(
      state.copyWith(
        isActing: false,
        clearBusy: true,
        statusMessage: AppsActionMessages.leftoversDeleted(removed.length),
      ),
    );
    await load(silent: true);
  }
}
