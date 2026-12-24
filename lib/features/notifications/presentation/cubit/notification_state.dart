import 'package:equatable/equatable.dart';

/// What the feature is doing: running or not, and the last thing it said.
class NotificationState extends Equatable {
  const NotificationState({
    this.isRunning = false,
    this.statusMessage,
    this.lastSummaryAt,
  });

  final bool isRunning;
  final String? statusMessage;
  final DateTime? lastSummaryAt;

  NotificationState copyWith({
    bool? isRunning,
    String? statusMessage,
    DateTime? lastSummaryAt,
    bool clearStatus = false,
  }) {
    return NotificationState(
      isRunning: isRunning ?? this.isRunning,
      statusMessage: clearStatus ? null : (statusMessage ?? this.statusMessage),
      lastSummaryAt: lastSummaryAt ?? this.lastSummaryAt,
    );
  }

  @override
  List<Object?> get props => <Object?>[isRunning, statusMessage, lastSummaryAt];
}
