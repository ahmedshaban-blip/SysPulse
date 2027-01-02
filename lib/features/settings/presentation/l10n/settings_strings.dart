import '../../domain/entities/app_language.dart';
import 'settings_strings_ar.dart';
import 'settings_strings_en.dart';

/// Every word the settings screen shows, in both languages.
///
/// Hand-rolled on purpose: the app has no ARB pipeline, and a screen with two
/// languages does not need one. The English copy is also what the tests look
/// for, so changing a label here changes what the app calls a setting.
class SettingsStrings {
  const SettingsStrings({
    required this.title,
    required this.general,
    required this.monitoring,
    required this.safety,
    required this.notifications,
    required this.data,
    required this.advanced,
    required this.startWithWindows,
    required this.startupRegistered,
    required this.startupMissing,
    required this.startupStale,
    required this.startupLastRun,
    required this.startupNeverRun,
    required this.startupRepair,
    required this.startupRepaired,
    required this.startupRepairFailed,
    required this.startupCommand,
    required this.startupNotReady,
    required this.startupNotElevated,
    required this.startupOnBattery,
    required this.startupDetails,
    required this.startupRunsElevated,
    required this.startupStartsOnBattery,
    required this.startupLastResult,
    required this.startupYes,
    required this.startupNo,
    required this.startMinimized,
    required this.singleInstance,
    required this.checkForUpdates,
    required this.language,
    required this.theme,
    required this.themeDark,
    required this.themeLight,
    required this.themeSystem,
    required this.english,
    required this.arabic,
    required this.refreshInterval,
    required this.widgetMetric,
    required this.metricCpu,
    required this.metricMemory,
    required this.metricBoth,
    required this.widgetLayer,
    required this.layerAlwaysOnTop,
    required this.layerDesktopOnly,
    required this.networkSpeed,
    required this.networkDownload,
    required this.networkUpload,
    required this.networkBoth,
    required this.networkSpeedCompact,
    required this.networkSpeedExpanded,
    required this.maintenance,
    required this.maintenanceInterval,
    required this.intervalEvery15Minutes,
    required this.intervalEvery30Minutes,
    required this.intervalHourly,
    required this.intervalDaily,
    required this.intervalWeekly,
    required this.intervalMonthly,
    required this.intervalCustom,
    required this.intervalValueLabel,
    required this.intervalUnitLabel,
    required this.unitMinutes,
    required this.unitHours,
    required this.unitDays,
    required this.unitWeeks,
    required this.unitMonths,
    required this.maintenanceNextRun,
    required this.maintenanceDueNow,
    required this.maintenanceDisabled,
    required this.weeklyCleanup,
    required this.weeklyCleanupHint,
    required this.weeklyCleanupOn,
    required this.weeklyCleanupOff,
    required this.lastCleanupNever,
    required this.lastCleanupAt,
    required this.idlePurge,
    required this.idlePurgeHint,
    required this.idlePurgeOn,
    required this.idlePurgeOff,
    required this.focusPurge,
    required this.focusPurgeOn,
    required this.focusPurgeOff,
    required this.heavyCpu,
    required this.heavyMemory,
    required this.seconds,
    required this.percent,
    required this.megabytes,
    required this.confirmKill,
    required this.confirmFreeze,
    required this.restorePoint,
    required this.protectedProcesses,
    required this.exceptions,
    required this.add,
    required this.remove,
    required this.emptyList,
    required this.alertOnHeavyApp,
    required this.dailySummary,
    required this.quietHours,
    required this.logRetention,
    required this.days,
    required this.exportLog,
    required this.clearLog,
    required this.exportSettings,
    required this.importSettings,
    required this.diagnostics,
    required this.elevation,
    required this.administrator,
    required this.standardUser,
    required this.logPath,
    required this.pasteDocument,
    required this.apply,
    required this.installVersion,
    required this.checkingForUpdates,
    required this.checkForUpdatesHint,
    required this.upToDate,
    required this.updateAvailable,
    required this.updateCheckFailed,
    required this.updateCheckFailedUnknown,
    required this.startupRejected,
    required this.startupDialogTitle,
    required this.close,
    required this.startWithWindowsLabel,
    required this.startWithWindowsNote,
    required this.readingStartup,
    required this.startupEntry,
    required this.noStartupEntry,
    required this.startupFailed,
    required this.startupOn,
    required this.startupOff,
    required this.minimizedOn,
    required this.minimizedOff,
    required this.dailyOn,
    required this.dailyOff,
    required this.restoreOn,
    required this.restoreOff,
    required this.alreadyProtected,
    required this.alreadyOnList,
    required this.addedProtected,
    required this.alreadyException,
    required this.addedException,
    required this.diagnosticsOn,
    required this.diagnosticsOff,
    required this.settingsExported,
    required this.notSettingsDoc,
    required this.settingsImported,
    required this.clearLogsFailed,
    required this.logsCleared,
    required this.exportLogFailed,
    required this.logExported,
    required this.copyPath,
    required this.showInFolder,
    required this.pathCopied,
    required this.elevatedNote,
    required this.standardNote,
  });

  final String title;
  final String general;
  final String monitoring;
  final String safety;
  final String notifications;
  final String data;
  final String advanced;
  final String startWithWindows;

  /// The real state of the start-with-Windows entry, read from Windows.
  final String startupRegistered;
  final String startupMissing;
  final String startupStale;
  final String startupLastRun;
  final String startupNeverRun;
  final String startupRepair;
  final String startupRepaired;
  final String startupRepairFailed;
  final String startupCommand;

  /// The entry exists but Windows will not start it the way SysPulse needs.
  final String startupNotReady;
  final String startupNotElevated;
  final String startupOnBattery;

  /// The technical facts, behind a disclosure instead of on the main line.
  final String startupDetails;
  final String startupRunsElevated;
  final String startupStartsOnBattery;
  final String startupLastResult;
  final String startupYes;
  final String startupNo;
  final String startMinimized;
  final String singleInstance;
  final String checkForUpdates;
  final String language;
  final String theme;
  final String themeDark;
  final String themeLight;
  final String themeSystem;
  final String english;
  final String arabic;
  final String refreshInterval;
  final String widgetMetric;
  final String metricCpu;
  final String metricMemory;
  final String metricBoth;

  /// Where the floating widget sits: above everything, or on the desktop only.
  final String widgetLayer;
  final String layerAlwaysOnTop;
  final String layerDesktopOnly;

  /// Which direction the speed readouts show.
  final String networkSpeed;
  final String networkDownload;
  final String networkUpload;
  final String networkBoth;

  /// The two switches: the speed while the widget is compact, and while it is
  /// open.
  final String networkSpeedCompact;
  final String networkSpeedExpanded;

  /// The automatic jobs: the weekly temp cleanup, the idle trim and the Focus
  /// Mode trim.
  final String maintenance;

  /// How often the temp cleanup runs: the presets, the custom row and the line
  /// that says when it happens next.
  final String maintenanceInterval;
  final String intervalEvery15Minutes;
  final String intervalEvery30Minutes;
  final String intervalHourly;
  final String intervalDaily;
  final String intervalWeekly;
  final String intervalMonthly;
  final String intervalCustom;
  final String intervalValueLabel;
  final String intervalUnitLabel;
  final String unitMinutes;
  final String unitHours;
  final String unitDays;
  final String unitWeeks;
  final String unitMonths;

  /// `{when}` is the next run.
  final String maintenanceNextRun;
  final String maintenanceDueNow;
  final String maintenanceDisabled;
  final String weeklyCleanup;

  /// What the weekly cleanup is allowed to touch, said plainly.
  final String weeklyCleanupHint;
  final String weeklyCleanupOn;
  final String weeklyCleanupOff;
  final String lastCleanupNever;

  /// `{when}` is the date and time of the last run.
  final String lastCleanupAt;
  final String idlePurge;
  final String idlePurgeHint;
  final String idlePurgeOn;
  final String idlePurgeOff;
  final String focusPurge;
  final String focusPurgeOn;
  final String focusPurgeOff;
  final String heavyCpu;
  final String heavyMemory;
  final String seconds;
  final String percent;
  final String megabytes;
  final String confirmKill;
  final String confirmFreeze;
  final String restorePoint;
  final String protectedProcesses;
  final String exceptions;
  final String add;
  final String remove;
  final String emptyList;
  final String alertOnHeavyApp;
  final String dailySummary;
  final String quietHours;
  final String logRetention;
  final String days;
  final String exportLog;
  final String clearLog;
  final String exportSettings;
  final String importSettings;
  final String diagnostics;
  final String elevation;
  final String administrator;
  final String standardUser;
  final String logPath;
  final String pasteDocument;
  final String apply;
  final String installVersion;
  final String checkingForUpdates;
  final String checkForUpdatesHint;
  final String upToDate;
  final String updateAvailable;
  final String updateCheckFailed;
  final String updateCheckFailedUnknown;

  final String startupRejected;
  final String startupDialogTitle;
  final String close;
  final String startWithWindowsLabel;
  final String startWithWindowsNote;
  final String readingStartup;
  final String startupEntry;
  final String noStartupEntry;
  final String startupFailed;
  final String startupOn;
  final String startupOff;
  final String minimizedOn;
  final String minimizedOff;
  final String dailyOn;
  final String dailyOff;
  final String restoreOn;
  final String restoreOff;
  final String alreadyProtected;
  final String alreadyOnList;
  final String addedProtected;
  final String alreadyException;
  final String addedException;
  final String diagnosticsOn;
  final String diagnosticsOff;
  final String settingsExported;
  final String notSettingsDoc;
  final String settingsImported;
  final String clearLogsFailed;
  final String logsCleared;
  final String exportLogFailed;
  final String logExported;

  /// Next to the exported log's path: copy it, or open its folder with the
  /// file selected.
  final String copyPath;
  final String showInFolder;
  final String pathCopied;

  final String elevatedNote;
  final String standardNote;

  static SettingsStrings of(AppLanguage language) {
    switch (language) {
      case AppLanguage.arabic:
        return arabicStrings;
      case AppLanguage.english:
        return englishStrings;
    }
  }
}
