import 'package:equatable/equatable.dart';

import '../../domain/entities/windows_update_level.dart';

/// What the page states: which level is in effect, since when, and what the
/// last action said.
class WindowsUpdateState extends Equatable {
  const WindowsUpdateState({
    this.level = WindowsUpdateLevel.active,
    this.pausedUntil,
    this.disabledSince,
    this.isElevated = false,
    this.statusMessage,
    this.errorMessage,
    this.weeks = 2,
  });

  final WindowsUpdateLevel level;
  final DateTime? pausedUntil;
  final DateTime? disabledSince;
  final bool isElevated;
  final String? statusMessage;
  final String? errorMessage;

  /// The pause length the user picked, before pressing Pause.
  final int weeks;

  WindowsUpdateState copyWith({
    WindowsUpdateLevel? level,
    DateTime? pausedUntil,
    DateTime? disabledSince,
    bool? isElevated,
    String? statusMessage,
    String? errorMessage,
    int? weeks,
    bool clearPaused = false,
    bool clearDisabled = false,
    bool clearStatus = false,
    bool clearError = false,
  }) {
    return WindowsUpdateState(
      level: level ?? this.level,
      pausedUntil: clearPaused ? null : (pausedUntil ?? this.pausedUntil),
      disabledSince:
          clearDisabled ? null : (disabledSince ?? this.disabledSince),
      isElevated: isElevated ?? this.isElevated,
      statusMessage: clearStatus ? null : (statusMessage ?? this.statusMessage),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      weeks: weeks ?? this.weeks,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        level,
        pausedUntil,
        disabledSince,
        isElevated,
        statusMessage,
        errorMessage,
        weeks,
      ];
}
