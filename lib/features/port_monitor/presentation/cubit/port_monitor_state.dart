import 'package:equatable/equatable.dart';

import '../../../../core/windows/win32_port_monitor_service.dart';

enum PortFilterMode { all, devAndListening, establishedNetwork }

class PortMonitorState extends Equatable {
  const PortMonitorState({
    this.isLoading = false,
    this.connections = const <PortConnectionEntry>[],
    this.searchQuery = '',
    this.filterMode = PortFilterMode.devAndListening,
    this.statusMessage,
    this.errorMessage,
  });

  final bool isLoading;
  final List<PortConnectionEntry> connections;
  final String searchQuery;
  final PortFilterMode filterMode;
  final String? statusMessage;
  final String? errorMessage;

  int get listeningCount => connections.where((c) => c.isListening).length;
  int get establishedCount => connections.where((c) => c.isEstablished).length;
  int get devPortCount =>
      connections.where((c) => c.isCommonDevPort && c.isListening).length;

  List<PortConnectionEntry> get filteredConnections {
    final q = searchQuery.trim().toLowerCase();
    return connections.where((c) {
      if (filterMode == PortFilterMode.devAndListening && !c.isListening) {
        return false;
      }
      if (filterMode == PortFilterMode.establishedNetwork && !c.isEstablished) {
        return false;
      }
      if (q.isNotEmpty) {
        return c.localPort.toString().contains(q) ||
            c.executableName.toLowerCase().contains(q) ||
            c.displayName.toLowerCase().contains(q) ||
            c.remoteAddress.toLowerCase().contains(q) ||
            c.pid.toString().contains(q);
      }
      return true;
    }).toList();
  }

  PortMonitorState copyWith({
    bool? isLoading,
    List<PortConnectionEntry>? connections,
    String? searchQuery,
    PortFilterMode? filterMode,
    String? statusMessage,
    String? errorMessage,
    bool clearFeedback = false,
  }) {
    return PortMonitorState(
      isLoading: isLoading ?? this.isLoading,
      connections: connections ?? this.connections,
      searchQuery: searchQuery ?? this.searchQuery,
      filterMode: filterMode ?? this.filterMode,
      statusMessage:
          clearFeedback ? null : (statusMessage ?? this.statusMessage),
      errorMessage: clearFeedback ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        isLoading,
        connections,
        searchQuery,
        filterMode,
        statusMessage,
        errorMessage,
      ];
}
