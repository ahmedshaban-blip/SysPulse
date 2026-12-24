import '../../../settings/domain/entities/app_language.dart';
import 'optimizer_strings_ar.dart';
import 'optimizer_strings_en.dart';

/// Every word the RAM Optimizer says.
class OptimizerStrings {
  const OptimizerStrings({
    required this.memTitle,
    required this.memSubtitle,
    required this.cpuTitle,
    required this.cpuSubtitle,
    required this.purgeTitle,
    required this.purgeSubtitle,
    required this.reclaimed,
    required this.purgeNow,
    required this.trimming,
    required this.autoCleanTitle,
    required this.autoCleanNote,
    required this.ramThreshold,
    required this.sustained,
    required this.spikeTitle,
    required this.spikeNote,
    required this.spikePercent,
    required this.duration,
    required this.backgroundOnly,
    required this.ecoIdle,
    required this.belowNormal,
    required this.restoreAll,
    required this.watching,
    required this.spikeGuardHint,
    required this.logLine,
    required this.planTitle,
    required this.refreshPlans,
    required this.activeScheme,
    required this.detecting,
    required this.quietPreset,
    required this.balanced,
    required this.highPerf,
    required this.schemes,
    required this.active,
    required this.planSwitched,
    required this.planFailed,
    required this.planActive,
    required this.planUnavailable,
  });

  final String memTitle;
  final String memSubtitle;
  final String cpuTitle;
  final String cpuSubtitle;
  final String purgeTitle;
  final String purgeSubtitle;
  final String reclaimed;
  final String purgeNow;
  final String trimming;
  final String autoCleanTitle;
  final String autoCleanNote;
  final String ramThreshold;
  final String sustained;
  final String spikeTitle;
  final String spikeNote;
  final String spikePercent;
  final String duration;
  final String backgroundOnly;
  final String ecoIdle;
  final String belowNormal;
  final String restoreAll;
  final String watching;
  final String spikeGuardHint;
  final String logLine;
  final String planTitle;
  final String refreshPlans;
  final String activeScheme;
  final String detecting;
  final String quietPreset;
  final String balanced;
  final String highPerf;
  final String schemes;
  final String active;
  final String planSwitched;
  final String planFailed;
  final String planActive;
  final String planUnavailable;

  static OptimizerStrings of(AppLanguage language) {
    switch (language) {
      case AppLanguage.arabic:
        return arabicOptimizerStrings;
      case AppLanguage.english:
        return englishOptimizerStrings;
    }
  }
}
