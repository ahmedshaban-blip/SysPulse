import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/service_action_result.dart';
import '../../domain/entities/windows_service.dart';
import '../../../../core/l10n/l10n_fill.dart';
import '../../domain/repositories/services_repository.dart';
import '../l10n/service_strings.dart';
import '../l10n/service_strings_en.dart';
import 'service_action_kind.dart';
import 'service_action_messages.dart';
import 'services_manager_state.dart';

class ServicesManagerCubit extends Cubit<ServicesManagerState> {
  ServicesManagerCubit({
    required ServicesRepository repository,
    this.strings = englishServiceStrings,
  })  : _repository = repository,
        super(ServicesManagerState(isElevated: repository.isElevated()));

  final ServicesRepository _repository;

  /// The words its messages are built from; the view sets the language.
  ServiceStrings strings;

  void setStrings(ServiceStrings next) => strings = next;

  /// Reads the list from the SCM. [silent] keeps the table on screen while a
  /// post-action refresh runs.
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
      final List<WindowsService> services = await _repository.listServices();
      if (isClosed) return;
      emit(
        state.copyWith(
          isLoading: false,
          services: services,
          isElevated: _repository.isElevated(),
          lastLoadedAt: DateTime.now(),
        ),
      );
    } catch (error) {
      if (isClosed) return;
      emit(
        state.copyWith(
          isLoading: false,
          loadError: fillTemplate(strings.readFailed, <String, String>{
            'error': '$error',
          }),
        ),
      );
    }
  }

  void setSearchQuery(String query) =>
      emit(state.copyWith(searchQuery: query, clearMessages: true));

  void setFilter(ServicesFilter filter) =>
      emit(state.copyWith(filter: filter, clearMessages: true));

  void setAdvancedMode(bool enabled) =>
      emit(state.copyWith(isAdvancedMode: enabled, clearMessages: true));

  void dismissFeedback() => emit(state.copyWith(clearMessages: true));

  /// Runs one action and reports what Windows actually said.
  Future<void> perform(
    ServiceActionKind kind,
    WindowsService service, {
    ServiceStartType? startType,
    bool delayed = false,
  }) async {
    if (state.isActing) return;
    if (!_isAllowed(service)) {
      emit(state.copyWith(
          errorMessage: ServiceActionMessages.refusal(service, strings)));
      return;
    }
    emit(
      state.copyWith(
        isActing: true,
        busyServiceName: service.name,
        clearMessages: true,
      ),
    );
    final ServiceActionResult result = switch (kind) {
      ServiceActionKind.start => await _repository.start(service),
      ServiceActionKind.stop => await _repository.stop(service),
      ServiceActionKind.restart => await _repository.restart(service),
      ServiceActionKind.startupType => await _repository.setStartType(
          service,
          startType ?? service.startType,
          delayed: delayed,
        ),
    };
    if (isClosed) return;
    if (!result.isSuccess) {
      emit(
        state.copyWith(
          isActing: false,
          clearBusy: true,
          errorMessage: ServiceActionMessages.failure(result, service, strings),
        ),
      );
      return;
    }
    final String? label = startType == null
        ? null
        : WindowsService.describeStartup(startType, delayed);
    emit(
      state.copyWith(
        isActing: false,
        clearBusy: true,
        statusMessage: ServiceActionMessages.success(
          kind,
          service,
          strings,
          startupLabel: label,
        ),
      ),
    );
    await load(silent: true);
  }

  Future<void> requestElevation() async {
    final bool accepted = await _repository.requestElevation();
    if (isClosed) return;
    emit(
      state.copyWith(
        isElevated: _repository.isElevated(),
        errorMessage: accepted ? null : strings.elevationCancelled,
        clearMessages: accepted,
      ),
    );
  }

  bool _isAllowed(WindowsService service) {
    // Without an administrator token every call comes back access denied, and
    // a half-run action that reports success is worse than a disabled control.
    if (!_repository.isElevated()) return false;
    if (!service.canBeControlled) return false;
    if (service.isProtected && !state.isAdvancedMode) return false;
    return true;
  }
}
