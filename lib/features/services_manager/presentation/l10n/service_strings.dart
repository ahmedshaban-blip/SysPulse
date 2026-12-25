import '../../../settings/domain/entities/app_language.dart';
import 'service_strings_ar.dart';
import 'service_strings_en.dart';

/// Every word the Services Manager says: the header, the table, the toolbar,
/// the two dialogs and the cubit's action messages.
class ServiceStrings {
  const ServiceStrings({
    required this.breadcrumb,
    required this.title,
    required this.elevatedHint,
    required this.standardHint,
    required this.adminElevated,
    required this.standardUser,
    required this.elevateUac,
    required this.loading,
    required this.refresh,
    required this.elevatedBanner,
    required this.standardBanner,
    required this.elevateNow,
    required this.advancedOn,
    required this.advancedOff,
    required this.searchHint,
    required this.shortcutHint,
    required this.filterAll,
    required this.filterRunning,
    required this.filterAutomatic,
    required this.filterThirdParty,
    required this.columnService,
    required this.columnStatus,
    required this.columnStartup,
    required this.columnLogon,
    required this.columnPid,
    required this.columnActions,
    required this.sectionServices,
    required this.sectionProtected,
    required this.start,
    required this.stop,
    required this.restart,
    required this.changeStartup,
    required this.moreActions,
    required this.copyName,
    required this.locked,
    required this.cannotControl,
    required this.started,
    required this.stopped,
    required this.restarted,
    required this.startupSet,
    required this.failureAccessDenied,
    required this.failureDisabled,
    required this.failureDependencies,
    required this.failureNotActive,
    required this.failureAlreadyRunning,
    required this.failureNotFound,
    required this.failureNoControl,
    required this.failureRefused,
    required this.failureProtectedByApp,
    required this.disabledUntilStop,
    required this.refusalDriver,
    required this.refusalProtected,
    required this.elevationCancelled,
    required this.readFailed,
    required this.advancedTitle,
    required this.advancedUnlocks,
    required this.advancedWarning,
    required this.cancel,
    required this.turnOnAdvanced,
    required this.protectedTitle,
    required this.protectedCritical,
    required this.protectedDetails,
    required this.protectedWarning,
    required this.anyway,
    required this.summary,
    required this.changeStartupType,
    required this.elevationNeeded,
    required this.emptyNoServices,
    required this.emptyFilter,
  });

  final String breadcrumb;
  final String title;
  final String elevatedHint;
  final String standardHint;
  final String adminElevated;
  final String standardUser;
  final String elevateUac;
  final String loading;
  final String refresh;
  final String elevatedBanner;
  final String standardBanner;
  final String elevateNow;
  final String advancedOn;
  final String advancedOff;
  final String searchHint;
  final String shortcutHint;
  final String filterAll;
  final String filterRunning;
  final String filterAutomatic;
  final String filterThirdParty;
  final String columnService;
  final String columnStatus;
  final String columnStartup;
  final String columnLogon;
  final String columnPid;
  final String columnActions;
  final String sectionServices;
  final String sectionProtected;
  final String start;
  final String stop;
  final String restart;
  final String changeStartup;
  final String moreActions;
  final String copyName;
  final String locked;
  final String cannotControl;

  /// `{name}` is the service's display name.
  final String started;
  final String stopped;
  final String restarted;

  /// `{name}` and `{startup}`.
  final String startupSet;
  final String failureAccessDenied;

  /// `{name}`.
  final String failureDisabled;
  final String failureDependencies;
  final String failureNotActive;
  final String failureAlreadyRunning;
  final String failureNotFound;
  final String failureNoControl;

  /// `{code}` is the Win32 error.
  final String failureRefused;

  /// The program that owns the service protects it: name the cause and the way
  /// out instead of saying "cannot control".
  final String failureProtectedByApp;

  /// A start type changed while the service is still running.
  final String disabledUntilStop;

  /// `{name}`.
  final String refusalDriver;
  final String refusalProtected;
  final String elevationCancelled;

  /// `{error}`.
  final String readFailed;
  final String advancedTitle;
  final String advancedUnlocks;
  final String advancedWarning;
  final String cancel;
  final String turnOnAdvanced;

  /// `{action}` and `{name}`.
  final String protectedTitle;
  final String protectedCritical;

  /// `{name}`, `{logon}` and `{startup}`.
  final String protectedDetails;
  final String protectedWarning;

  /// `{action}`.
  final String anyway;

  /// `{total}`, `{running}`, `{automatic}`, `{protected}`.
  final String summary;
  final String changeStartupType;
  final String elevationNeeded;
  final String emptyNoServices;
  final String emptyFilter;

  static ServiceStrings of(AppLanguage language) {
    switch (language) {
      case AppLanguage.arabic:
        return arabicServiceStrings;
      case AppLanguage.english:
        return englishServiceStrings;
    }
  }
}
