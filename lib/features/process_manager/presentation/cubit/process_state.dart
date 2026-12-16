import 'package:equatable/equatable.dart';

import '../../../../core/windows/win32_process_service.dart';

enum ProcessFilterMode { all, backgroundOnly, heavyRam }

enum ProcessSortField { ram, cpu, instances }

class ProcessState extends Equatable {
  const ProcessState({
    this.isLoading = true,
    this.allApps = const <GroupedAppProcess>[],
    this.totalSystemCpuPercent = 0.0,
    this.totalProcessCount = 0,
    this.searchQuery = '',
    this.filterMode = ProcessFilterMode.all,
    this.sortField = ProcessSortField.ram,
    this.statusMessage,
    this.errorMessage,
  });

  final bool isLoading;
  final List<GroupedAppProcess> allApps;
  final double totalSystemCpuPercent;
  final int totalProcessCount;
  final String searchQuery;
  final ProcessFilterMode filterMode;
  final ProcessSortField sortField;
  final String? statusMessage;
  final String? errorMessage;

  List<GroupedAppProcess> get filteredApps {
    final query = searchQuery.trim().toLowerCase();
    final filtered = allApps.where((app) {
      if (filterMode == ProcessFilterMode.backgroundOnly &&
          !app.isBackgroundOrTray) {
        return false;
      }
      if (filterMode == ProcessFilterMode.heavyRam && app.totalRamMb < 150) {
        return false;
      }
      if (query.isNotEmpty) {
        return app.displayName.toLowerCase().contains(query) ||
            app.executableName.toLowerCase().contains(query) ||
            app.pids.any((pid) => pid.toString().contains(query));
      }
      return true;
    }).toList();

    switch (sortField) {
      case ProcessSortField.ram:
        filtered.sort((a, b) => b.totalRamBytes.compareTo(a.totalRamBytes));
      case ProcessSortField.cpu:
        filtered.sort((a, b) => b.cpuPercent.compareTo(a.cpuPercent));
      case ProcessSortField.instances:
        filtered.sort((a, b) => b.instanceCount.compareTo(a.instanceCount));
    }
    return filtered;
  }

  int get backgroundAppCount =>
      allApps.where((app) => app.isBackgroundOrTray).length;

  ProcessState copyWith({
    bool? isLoading,
    List<GroupedAppProcess>? allApps,
    double? totalSystemCpuPercent,
    int? totalProcessCount,
    String? searchQuery,
    ProcessFilterMode? filterMode,
    ProcessSortField? sortField,
    String? statusMessage,
    String? errorMessage,
    bool clearFeedback = false,
  }) {
    return ProcessState(
      isLoading: isLoading ?? this.isLoading,
      allApps: allApps ?? this.allApps,
      totalSystemCpuPercent:
          totalSystemCpuPercent ?? this.totalSystemCpuPercent,
      totalProcessCount: totalProcessCount ?? this.totalProcessCount,
      searchQuery: searchQuery ?? this.searchQuery,
      filterMode: filterMode ?? this.filterMode,
      sortField: sortField ?? this.sortField,
      statusMessage:
          clearFeedback ? null : (statusMessage ?? this.statusMessage),
      errorMessage: clearFeedback ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        isLoading,
        allApps,
        totalSystemCpuPercent,
        totalProcessCount,
        searchQuery,
        filterMode,
        sortField,
        statusMessage,
        errorMessage,
      ];
}
