import 'package:equatable/equatable.dart';

class FocusModeState extends Equatable {
  const FocusModeState({
    this.isActive = false,
    this.isTransitioning = false,
    this.targetExecutables = const <String>[
      'brave.exe',
      'chrome.exe',
      'discord.exe',
      'spotify.exe',
      'onedrive.exe',
    ],
    this.activeAffectedApps = const <String>[],
    this.useSuspendMode = true,
    this.purgeRamOnActivate = true,
    this.switchPowerPlanOnActivate = true,
    this.targetPowerPlanGuid = '',
    this.previousPowerPlanGuid,
    this.lastRamFreedMb = 0.0,
    this.statusMessage,
  });

  final bool isActive;
  final bool isTransitioning;
  final List<String> targetExecutables;
  final List<String> activeAffectedApps;
  final bool useSuspendMode; // true = NtSuspendProcess (0% CPU), false = EcoQoS
  final bool purgeRamOnActivate;
  final bool switchPowerPlanOnActivate;
  final String targetPowerPlanGuid;
  final String? previousPowerPlanGuid;
  final double lastRamFreedMb;
  final String? statusMessage;

  FocusModeState copyWith({
    bool? isActive,
    bool? isTransitioning,
    List<String>? targetExecutables,
    List<String>? activeAffectedApps,
    bool? useSuspendMode,
    bool? purgeRamOnActivate,
    bool? switchPowerPlanOnActivate,
    String? targetPowerPlanGuid,
    String? previousPowerPlanGuid,
    bool clearPreviousPlan = false,
    double? lastRamFreedMb,
    String? statusMessage,
    bool clearStatus = false,
  }) {
    return FocusModeState(
      isActive: isActive ?? this.isActive,
      isTransitioning: isTransitioning ?? this.isTransitioning,
      targetExecutables: targetExecutables ?? this.targetExecutables,
      activeAffectedApps: activeAffectedApps ?? this.activeAffectedApps,
      useSuspendMode: useSuspendMode ?? this.useSuspendMode,
      purgeRamOnActivate: purgeRamOnActivate ?? this.purgeRamOnActivate,
      switchPowerPlanOnActivate:
          switchPowerPlanOnActivate ?? this.switchPowerPlanOnActivate,
      targetPowerPlanGuid: targetPowerPlanGuid ?? this.targetPowerPlanGuid,
      previousPowerPlanGuid: clearPreviousPlan
          ? null
          : (previousPowerPlanGuid ?? this.previousPowerPlanGuid),
      lastRamFreedMb: lastRamFreedMb ?? this.lastRamFreedMb,
      statusMessage:
          clearStatus ? null : (statusMessage ?? this.statusMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        isActive,
        isTransitioning,
        targetExecutables,
        activeAffectedApps,
        useSuspendMode,
        purgeRamOnActivate,
        switchPowerPlanOnActivate,
        targetPowerPlanGuid,
        previousPowerPlanGuid,
        lastRamFreedMb,
        statusMessage,
      ];
}
