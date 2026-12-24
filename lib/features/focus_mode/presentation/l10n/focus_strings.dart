import '../../../settings/domain/entities/app_language.dart';
import 'focus_strings_ar.dart';
import 'focus_strings_en.dart';

/// Every word Focus Mode says, status lines included.
class FocusStrings {
  const FocusStrings({
    required this.activeTitle,
    required this.standbyTitle,
    required this.activeSubtitle,
    required this.standbySubtitle,
    required this.applying,
    required this.deactivate,
    required this.activate,
    required this.pipelineTitle,
    required this.freezeMethodTitle,
    required this.freezeMethodSuspend,
    required this.freezeMethodEco,
    required this.purgeTitle,
    required this.purgeSubtitle,
    required this.planTitle,
    required this.planSubtitle,
    required this.targetPlan,
    required this.autoPlan,
    required this.targetsTitle,
    required this.addHint,
    required this.add,
    required this.quickAdd,
    required this.frozen,
    required this.removeFromProfile,
    required this.onLine,
    required this.methodSuspend,
    required this.methodThrottled,
    required this.offLine,
    required this.protectedGuard,
  });

  final String activeTitle;
  final String standbyTitle;
  final String activeSubtitle;
  final String standbySubtitle;
  final String applying;
  final String deactivate;
  final String activate;
  final String pipelineTitle;
  final String freezeMethodTitle;
  final String freezeMethodSuspend;
  final String freezeMethodEco;
  final String purgeTitle;
  final String purgeSubtitle;
  final String planTitle;
  final String planSubtitle;
  final String targetPlan;
  final String autoPlan;
  final String targetsTitle;
  final String addHint;
  final String add;
  final String quickAdd;
  final String frozen;
  final String removeFromProfile;
  final String onLine;
  final String methodSuspend;
  final String methodThrottled;
  final String offLine;
  final String protectedGuard;

  static FocusStrings of(AppLanguage language) {
    switch (language) {
      case AppLanguage.arabic:
        return arabicFocusStrings;
      case AppLanguage.english:
        return englishFocusStrings;
    }
  }
}
