import '../../../settings/domain/entities/app_language.dart';
import 'process_strings_ar.dart';
import 'process_strings_en.dart';

/// Every word the Process Monitor says.
class ProcessStrings {
  const ProcessStrings({
    required this.searchHint,
    required this.allTab,
    required this.backgroundTab,
    required this.heavyTab,
    required this.managedTab,
    required this.resumeAll,
    required this.sortRam,
    required this.sortCpu,
    required this.sortCount,
    required this.columnApp,
    required this.columnProcs,
    required this.columnRam,
    required this.columnCpu,
    required this.columnControls,
    required this.protected,
    required this.suspended,
    required this.eco,
    required this.background,
    required this.appPids,
    required this.ramValue,
    required this.systemCoreLocked,
    required this.disableEco,
    required this.enableEco,
    required this.ecoOn,
    required this.ecoShort,
    required this.resumeTooltip,
    required this.suspendTooltip,
    required this.resume,
    required this.suspend,
    required this.blockTooltip,
    required this.block,
    required this.killTree,
    required this.killTitle,
    required this.killBody,
    required this.cancel,
    required this.killConfirm,
    required this.restoredPriority,
    required this.accessDenied,
    required this.suspendedLine,
    required this.resumedLine,
    required this.couldNotToggle,
    required this.actionSuspend,
    required this.actionResume,
    required this.restoredAllPriority,
    required this.resumedAll,
    required this.terminated,
  });

  final String searchHint;
  final String allTab;
  final String backgroundTab;
  final String heavyTab;
  final String managedTab;
  final String resumeAll;
  final String sortRam;
  final String sortCpu;
  final String sortCount;
  final String columnApp;
  final String columnProcs;
  final String columnRam;
  final String columnCpu;
  final String columnControls;
  final String protected;
  final String suspended;
  final String eco;
  final String background;
  final String appPids;
  final String ramValue;
  final String systemCoreLocked;
  final String disableEco;
  final String enableEco;
  final String ecoOn;
  final String ecoShort;
  final String resumeTooltip;
  final String suspendTooltip;
  final String resume;
  final String suspend;
  final String blockTooltip;
  final String block;
  final String killTree;
  final String killTitle;
  final String killBody;
  final String cancel;
  final String killConfirm;
  final String restoredPriority;
  final String accessDenied;
  final String suspendedLine;
  final String resumedLine;
  final String couldNotToggle;
  final String actionSuspend;
  final String actionResume;
  final String restoredAllPriority;
  final String resumedAll;
  final String terminated;

  static ProcessStrings of(AppLanguage language) {
    switch (language) {
      case AppLanguage.arabic:
        return arabicProcessStrings;
      case AppLanguage.english:
        return englishProcessStrings;
    }
  }
}
