import 'package:equatable/equatable.dart';

import '../../../../core/windows/win32_app_blocker_service.dart';

class BlockerState extends Equatable {
  const BlockerState({
    this.isLoading = true,
    this.rules = const <BlockedAppRule>[],
    this.logs = const <BlockedAttemptLog>[],
    this.startupItems = const <StartupGuardItem>[],
    this.isWatchdogEnabled = true,
    this.isAdminElevated = false,
    this.statusMessage,
    this.errorMessage,
  });

  final bool isLoading;
  final List<BlockedAppRule> rules;
  final List<BlockedAttemptLog> logs;
  final List<StartupGuardItem> startupItems;
  final bool isWatchdogEnabled;
  final bool isAdminElevated;
  final String? statusMessage;
  final String? errorMessage;

  BlockerState copyWith({
    bool? isLoading,
    List<BlockedAppRule>? rules,
    List<BlockedAttemptLog>? logs,
    List<StartupGuardItem>? startupItems,
    bool? isWatchdogEnabled,
    bool? isAdminElevated,
    String? statusMessage,
    String? errorMessage,
    bool clearFeedback = false,
  }) {
    return BlockerState(
      isLoading: isLoading ?? this.isLoading,
      rules: rules ?? this.rules,
      logs: logs ?? this.logs,
      startupItems: startupItems ?? this.startupItems,
      isWatchdogEnabled: isWatchdogEnabled ?? this.isWatchdogEnabled,
      isAdminElevated: isAdminElevated ?? this.isAdminElevated,
      statusMessage:
          clearFeedback ? null : (statusMessage ?? this.statusMessage),
      errorMessage: clearFeedback ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        isLoading,
        rules,
        logs,
        startupItems,
        isWatchdogEnabled,
        isAdminElevated,
        statusMessage,
        errorMessage,
      ];
}
