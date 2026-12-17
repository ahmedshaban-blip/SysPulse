import 'package:equatable/equatable.dart';

import '../../../../core/windows/win32_services_guard_service.dart';

enum ServiceFilterMode { allSafe, telemetryAndUpdaters, runningOnly }

class ServicesGuardState extends Equatable {
  const ServicesGuardState({
    this.isLoading = false,
    this.services = const <WindowsServiceEntry>[],
    this.searchQuery = '',
    this.filterMode = ServiceFilterMode.telemetryAndUpdaters,
    this.isAdminElevated = false,
    this.busyServiceName,
    this.statusMessage,
    this.errorMessage,
  });

  final bool isLoading;
  final List<WindowsServiceEntry> services;
  final String searchQuery;
  final ServiceFilterMode filterMode;
  final bool isAdminElevated;
  final String? busyServiceName;
  final String? statusMessage;
  final String? errorMessage;

  int get runningCount => services.where((s) => s.isRunning).length;

  int get telemetryOrUpdaterCount => services
      .where(
        (s) =>
            s.category == ServiceGuardCategory.telemetry ||
            s.category == ServiceGuardCategory.updater,
      )
      .length;

  List<WindowsServiceEntry> get filteredServices {
    final q = searchQuery.trim().toLowerCase();
    return services.where((s) {
      if (filterMode == ServiceFilterMode.telemetryAndUpdaters &&
          s.category != ServiceGuardCategory.telemetry &&
          s.category != ServiceGuardCategory.updater) {
        return false;
      }
      if (filterMode == ServiceFilterMode.runningOnly && !s.isRunning) {
        return false;
      }
      if (q.isNotEmpty) {
        return s.serviceName.toLowerCase().contains(q) ||
            s.displayName.toLowerCase().contains(q);
      }
      return true;
    }).toList();
  }

  ServicesGuardState copyWith({
    bool? isLoading,
    List<WindowsServiceEntry>? services,
    String? searchQuery,
    ServiceFilterMode? filterMode,
    bool? isAdminElevated,
    String? busyServiceName,
    bool clearBusy = false,
    String? statusMessage,
    String? errorMessage,
    bool clearFeedback = false,
  }) {
    return ServicesGuardState(
      isLoading: isLoading ?? this.isLoading,
      services: services ?? this.services,
      searchQuery: searchQuery ?? this.searchQuery,
      filterMode: filterMode ?? this.filterMode,
      isAdminElevated: isAdminElevated ?? this.isAdminElevated,
      busyServiceName:
          clearBusy ? null : (busyServiceName ?? this.busyServiceName),
      statusMessage:
          clearFeedback ? null : (statusMessage ?? this.statusMessage),
      errorMessage: clearFeedback ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        isLoading,
        services,
        searchQuery,
        filterMode,
        isAdminElevated,
        busyServiceName,
        statusMessage,
        errorMessage,
      ];
}
