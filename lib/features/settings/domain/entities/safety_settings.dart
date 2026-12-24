import 'package:equatable/equatable.dart';

class SafetySettings extends Equatable {
  const SafetySettings({
    this.confirmBeforeKill = true,
    this.confirmBeforeFreeze = true,
    this.restorePointBeforeCleaning = true,
    this.protectedProcesses = const <String>[],
    this.exceptions = const <String>[],
  });

  final bool confirmBeforeKill;
  final bool confirmBeforeFreeze;
  final bool restorePointBeforeCleaning;

  /// Extra executables the user added to the do-not-touch list.
  final List<String> protectedProcesses;

  /// Executables the user allowed past the confirmations.
  final List<String> exceptions;

  SafetySettings copyWith({
    bool? confirmBeforeKill,
    bool? confirmBeforeFreeze,
    bool? restorePointBeforeCleaning,
    List<String>? protectedProcesses,
    List<String>? exceptions,
  }) {
    return SafetySettings(
      confirmBeforeKill: confirmBeforeKill ?? this.confirmBeforeKill,
      confirmBeforeFreeze: confirmBeforeFreeze ?? this.confirmBeforeFreeze,
      restorePointBeforeCleaning:
          restorePointBeforeCleaning ?? this.restorePointBeforeCleaning,
      protectedProcesses: protectedProcesses ?? this.protectedProcesses,
      exceptions: exceptions ?? this.exceptions,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        confirmBeforeKill,
        confirmBeforeFreeze,
        restorePointBeforeCleaning,
        protectedProcesses,
        exceptions,
      ];
}
