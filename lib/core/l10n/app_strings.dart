import '../../features/settings/domain/entities/app_language.dart';
import 'app_strings_ar.dart';
import 'app_strings_en.dart';

/// The app-wide chrome: the dashboard's rail and the window's own controls.
///
/// Feature views keep their own copy for now; this is the shell every screen
/// shares, so a language change is visible everywhere the shell is.
class AppStrings {
  const AppStrings({
    required this.sectionCore,
    required this.sectionExecution,
    required this.sectionCatalog,
    required this.processMonitor,
    required this.ramOptimizer,
    required this.diskCleaner,
    required this.focusMode,
    required this.soloMode,
    required this.windowsUpdate,
    required this.appBlocker,
    required this.portMonitor,
    required this.appsManager,
    required this.servicesManager,
    required this.settings,
    required this.showWidget,
    required this.hideWidget,
    required this.switchToLight,
    required this.switchToDark,
    required this.minimizeToTray,
    required this.minimize,
    required this.maximize,
    required this.backToDashboard,
    required this.trayOpen,
    required this.trayQuick,
    required this.trayFocus,
    required this.trayPurge,
    required this.trayWidget,
    required this.widgetLayer,
    required this.layerAlwaysOnTop,
    required this.layerDesktopOnly,
    required this.layerAlwaysOnTopHint,
    required this.layerDesktopOnlyHint,
    required this.widgetAppearsOnPick,
    required this.trayExit,
    required this.cpu,
    required this.ram,
    required this.networkDownArrow,
    required this.networkUpArrow,
    required this.diskFree,
    required this.hideToTrayWatchdog,
    required this.systemHealthIndex,
    required this.groupedAppsSummary,
    required this.watchdogActive,
    required this.watchdogPaused,
    required this.lastPurge,
    required this.purgeHint,
    required this.purgeRamNow,
    required this.adminElevatedCard,
    required this.standardUserCard,
    required this.adminCardNote,
    required this.standardCardNote,
    required this.onBadge,
    required this.backToDashboardTooltip,
    required this.backToDashboardHint,
    required this.diskFreeValue,
    required this.driveLetter,
    required this.trayTooltip,
    required this.trayTitle,
    required this.toastFreed,
    required this.toastStandby,
    required this.watchdogActiveBadge,
    required this.watchdogPausedBadge,
    required this.quickControlTitle,
    required this.live,
    required this.ramLoad,
    required this.cpuLoad,
    required this.diskPrefix,
    required this.gbFreeSuffix,
    required this.topApps,
    required this.loadingTelemetry,
    required this.kill,
    required this.purgingRam,
    required this.purgeRamNowButton,
    required this.openDashboard,
    required this.elevateUac,
  });

  final String sectionCore;
  final String sectionExecution;
  final String sectionCatalog;
  final String processMonitor;
  final String ramOptimizer;
  final String diskCleaner;
  final String focusMode;
  final String soloMode;
  final String windowsUpdate;
  final String appBlocker;
  final String portMonitor;
  final String appsManager;
  final String servicesManager;
  final String settings;
  final String showWidget;
  final String hideWidget;
  final String switchToLight;
  final String switchToDark;
  final String minimizeToTray;
  final String minimize;
  final String maximize;
  final String backToDashboard;
  final String trayOpen;
  final String trayQuick;
  final String trayFocus;
  final String trayPurge;
  final String trayWidget;

  /// Where the floating widget sits. The same three words the settings screen
  /// uses, offered wherever the widget is shown.
  final String widgetLayer;
  final String layerAlwaysOnTop;
  final String layerDesktopOnly;
  final String layerAlwaysOnTopHint;
  final String layerDesktopOnlyHint;
  final String widgetAppearsOnPick;
  final String trayExit;
  final String cpu;
  final String ram;

  /// The two arrows that label the speed pills. Symbols, so both languages use
  /// the same ones.
  final String networkDownArrow;
  final String networkUpArrow;

  /// `{letter}` is the drive letter.
  final String diskFree;
  final String hideToTrayWatchdog;

  /// `{score}` is the 0-100 health index.
  final String systemHealthIndex;

  /// `{apps}` and `{background}`.
  final String groupedAppsSummary;
  final String watchdogActive;
  final String watchdogPaused;
  final String lastPurge;
  final String purgeHint;
  final String purgeRamNow;
  final String purgingRam;
  final String adminElevatedCard;
  final String standardUserCard;
  final String adminCardNote;
  final String standardCardNote;
  final String onBadge;
  final String backToDashboardTooltip;
  final String backToDashboardHint;
  final String diskFreeValue;
  final String driveLetter;
  final String trayTooltip;
  final String trayTitle;
  final String toastFreed;
  final String toastStandby;
  final String watchdogActiveBadge;
  final String watchdogPausedBadge;
  final String quickControlTitle;
  final String live;
  final String ramLoad;
  final String cpuLoad;
  final String diskPrefix;
  final String gbFreeSuffix;
  final String topApps;
  final String loadingTelemetry;
  final String kill;
  final String purgeRamNowButton;
  final String openDashboard;
  final String elevateUac;

  static AppStrings of(AppLanguage language) {
    switch (language) {
      case AppLanguage.arabic:
        return arabicAppStrings;
      case AppLanguage.english:
        return englishAppStrings;
    }
  }
}
