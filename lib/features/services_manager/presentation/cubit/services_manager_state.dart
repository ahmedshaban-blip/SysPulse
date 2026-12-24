import 'package:equatable/equatable.dart';

import '../../domain/entities/windows_service.dart';
import '../l10n/service_strings_en.dart';

/// Which slice of the list the toolbar is showing.
enum ServicesFilter { all, running, automatic, thirdParty }

/// One titled block of rows. Protected services are kept in their own block so
/// they are never buried inside the normal list.
/// Which half of the table a group belongs to. The words live in the strings
/// table, not in the state, so a language change re-labels the group.
enum ServiceSectionKind { standard, protected }

class ServiceSection extends Equatable {
  const ServiceSection({required this.kind, required this.services});

  final ServiceSectionKind kind;
  final List<WindowsService> services;

  /// The English label, kept as a stable key for the state tests; the view
  /// reads the live language from the strings table instead.
  String get title => kind == ServiceSectionKind.protected
      ? englishServiceStrings.sectionProtected
      : englishServiceStrings.sectionServices;

  @override
  List<Object?> get props => <Object?>[kind, services];
}

class ServicesManagerState extends Equatable {
  const ServicesManagerState({
    this.isLoading = false,
    this.isActing = false,
    this.services = const <WindowsService>[],
    this.searchQuery = '',
    this.filter = ServicesFilter.all,
    this.isAdvancedMode = false,
    this.isElevated = false,
    this.busyServiceName,
    this.statusMessage,
    this.errorMessage,
    this.loadError,
    this.lastLoadedAt,
  });

  final bool isLoading;
  final bool isActing;
  final List<WindowsService> services;
  final String searchQuery;
  final ServicesFilter filter;
  final bool isAdvancedMode;
  final bool isElevated;
  final String? busyServiceName;
  final String? statusMessage;
  final String? errorMessage;
  final String? loadError;
  final DateTime? lastLoadedAt;

  int get runningCount =>
      services.where((WindowsService s) => s.isRunning).length;

  int get automaticCount => services
      .where((WindowsService s) => s.startType == ServiceStartType.automatic)
      .length;

  int get thirdPartyCount =>
      services.where((WindowsService s) => !s.isWindowsBinary).length;

  int get protectedCount =>
      services.where((WindowsService s) => s.isProtected).length;

  List<WindowsService> get visibleServices {
    final String query = searchQuery.trim().toLowerCase();
    final matches = services.where((WindowsService service) {
      if (filter == ServicesFilter.running && !service.isRunning) return false;
      if (filter == ServicesFilter.automatic &&
          service.startType != ServiceStartType.automatic) {
        return false;
      }
      if (filter == ServicesFilter.thirdParty && service.isWindowsBinary) {
        return false;
      }
      if (query.isEmpty) return true;
      return service.name.toLowerCase().contains(query) ||
          service.displayName.toLowerCase().contains(query) ||
          service.logonAs.toLowerCase().contains(query);
    }).toList();

    matches.sort((WindowsService a, WindowsService b) {
      if (a.isProtected != b.isProtected) return a.isProtected ? 1 : -1;
      if (a.isRunning != b.isRunning) return a.isRunning ? -1 : 1;
      return a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase());
    });
    return matches;
  }

  List<ServiceSection> get sections {
    final List<WindowsService> visible = visibleServices;
    final standard =
        visible.where((WindowsService s) => !s.isProtected).toList();
    final protected =
        visible.where((WindowsService s) => s.isProtected).toList();
    return <ServiceSection>[
      if (standard.isNotEmpty)
        ServiceSection(kind: ServiceSectionKind.standard, services: standard),
      if (protected.isNotEmpty)
        ServiceSection(kind: ServiceSectionKind.protected, services: protected),
    ];
  }

  ServicesManagerState copyWith({
    bool? isLoading,
    bool? isActing,
    List<WindowsService>? services,
    String? searchQuery,
    ServicesFilter? filter,
    bool? isAdvancedMode,
    bool? isElevated,
    String? busyServiceName,
    bool clearBusy = false,
    String? statusMessage,
    String? errorMessage,
    String? loadError,
    bool clearMessages = false,
    DateTime? lastLoadedAt,
  }) {
    return ServicesManagerState(
      isLoading: isLoading ?? this.isLoading,
      isActing: isActing ?? this.isActing,
      services: services ?? this.services,
      searchQuery: searchQuery ?? this.searchQuery,
      filter: filter ?? this.filter,
      isAdvancedMode: isAdvancedMode ?? this.isAdvancedMode,
      isElevated: isElevated ?? this.isElevated,
      busyServiceName:
          clearBusy ? null : (busyServiceName ?? this.busyServiceName),
      statusMessage:
          clearMessages ? null : (statusMessage ?? this.statusMessage),
      errorMessage: clearMessages ? null : (errorMessage ?? this.errorMessage),
      loadError: clearMessages ? null : (loadError ?? this.loadError),
      lastLoadedAt: lastLoadedAt ?? this.lastLoadedAt,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        isLoading,
        isActing,
        services,
        searchQuery,
        filter,
        isAdvancedMode,
        isElevated,
        busyServiceName,
        statusMessage,
        errorMessage,
        loadError,
        lastLoadedAt,
      ];
}
