import 'package:equatable/equatable.dart';

import '../../domain/entities/update_action_outcome.dart';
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
    this.stillEnabled = const <String>[],
    this.lastAction = UpdateActionKind.none,
    this.lastOutcome = UpdateOutcome.none,
    this.keyBackups = const <String>[],
  });

  final WindowsUpdateLevel level;
  final DateTime? pausedUntil;
  final DateTime? disabledSince;
  final bool isElevated;
  final String? statusMessage;
  final String? errorMessage;

  /// The pause length the user picked, before pressing Pause.
  final int weeks;

  /// Services the last action could not turn off, so the card can name them
  /// instead of claiming a full disable.
  final List<String> stillEnabled;

  /// The .reg copies taken before a write, so the card can show where they are
  /// and recovery never depends on this app.
  final List<String> keyBackups;

  /// The control the user pressed last, and how it ended.
  final UpdateActionKind lastAction;
  final UpdateOutcome lastOutcome;

  WindowsUpdateState copyWith({
    WindowsUpdateLevel? level,
    DateTime? pausedUntil,
    DateTime? disabledSince,
    bool? isElevated,
    String? statusMessage,
    String? errorMessage,
    int? weeks,
    List<String>? stillEnabled,
    UpdateActionKind? lastAction,
    UpdateOutcome? lastOutcome,
    List<String>? keyBackups,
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
      stillEnabled: stillEnabled ?? this.stillEnabled,
      lastAction: lastAction ?? this.lastAction,
      lastOutcome: lastOutcome ?? this.lastOutcome,
      keyBackups: keyBackups ?? this.keyBackups,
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
        stillEnabled,
        lastAction,
        lastOutcome,
        keyBackups,
      ];
}
