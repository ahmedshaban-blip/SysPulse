import 'package:equatable/equatable.dart';

import '../../domain/entities/installed_app.dart';
import 'app_section.dart';

/// Which slice of the list the toolbar is showing.
enum AppsFilter { all, applications, system, store }

class AppsManagerState extends Equatable {
  const AppsManagerState({
    this.isLoading = false,
    this.isActing = false,
    this.apps = const <InstalledApp>[],
    this.searchQuery = '',
    this.filter = AppsFilter.all,
    this.isElevated = false,
    this.busyAppId,
    this.statusMessage,
    this.errorMessage,
    this.loadError,
    this.lastLoadedAt,
  });

  final bool isLoading;
  final bool isActing;
  final List<InstalledApp> apps;
  final String searchQuery;
  final AppsFilter filter;
  final bool isElevated;
  final String? busyAppId;
  final String? statusMessage;
  final String? errorMessage;
  final String? loadError;
  final DateTime? lastLoadedAt;

  int get applicationCount =>
      apps.where((InstalledApp a) => a.kind == AppKind.application).length;

  int get systemCount =>
      apps.where((InstalledApp a) => a.kind == AppKind.systemComponent).length;

  int get storeCount =>
      apps.where((InstalledApp a) => a.kind == AppKind.storeApp).length;

  int get blockedCount => apps.where((InstalledApp a) => !a.canRemove).length;

  int get totalBytes =>
      apps.fold(0, (int sum, InstalledApp a) => sum + a.estimatedBytes);

  String get totalSizeLabel => totalBytes >= 1024 * 1024 * 1024
      ? '${(totalBytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB'
      : '${(totalBytes / (1024 * 1024)).round()} MB';

  List<InstalledApp> get visibleApps {
    final String query = searchQuery.trim().toLowerCase();
    final matches = apps.where((InstalledApp app) {
      if (filter == AppsFilter.applications && app.kind != AppKind.application) {
        return false;
      }
      if (filter == AppsFilter.system && app.kind != AppKind.systemComponent) {
        return false;
      }
      if (filter == AppsFilter.store && app.kind != AppKind.storeApp) {
        return false;
      }
      if (query.isEmpty) return true;
      return app.displayName.toLowerCase().contains(query) ||
          app.publisher.toLowerCase().contains(query) ||
          app.installLocation.toLowerCase().contains(query);
    }).toList();

    matches.sort((InstalledApp a, InstalledApp b) {
      final bool aSystem = a.kind == AppKind.systemComponent;
      final bool bSystem = b.kind == AppKind.systemComponent;
      if (aSystem != bSystem) return aSystem ? 1 : -1;
      return a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase());
    });
    return matches;
  }

  List<AppSection> get sections {
    final List<InstalledApp> visible = visibleApps;
    final standard = visible
        .where((InstalledApp a) => a.kind != AppKind.systemComponent)
        .toList();
    final system = visible
        .where((InstalledApp a) => a.kind == AppKind.systemComponent)
        .toList();
    return <AppSection>[
      if (standard.isNotEmpty)
        AppSection(title: 'APPLICATIONS', apps: standard, isSystem: false),
      if (system.isNotEmpty)
        AppSection(title: 'SYSTEM COMPONENTS', apps: system, isSystem: true),
    ];
  }

  AppsManagerState copyWith({
    bool? isLoading,
    bool? isActing,
    List<InstalledApp>? apps,
    String? searchQuery,
    AppsFilter? filter,
    bool? isElevated,
    String? busyAppId,
    bool clearBusy = false,
    String? statusMessage,
    String? errorMessage,
    String? loadError,
    bool clearMessages = false,
    DateTime? lastLoadedAt,
  }) {
    return AppsManagerState(
      isLoading: isLoading ?? this.isLoading,
      isActing: isActing ?? this.isActing,
      apps: apps ?? this.apps,
      searchQuery: searchQuery ?? this.searchQuery,
      filter: filter ?? this.filter,
      isElevated: isElevated ?? this.isElevated,
      busyAppId: clearBusy ? null : (busyAppId ?? this.busyAppId),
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
        apps,
        searchQuery,
        filter,
        isElevated,
        busyAppId,
        statusMessage,
        errorMessage,
        loadError,
        lastLoadedAt,
      ];
}
