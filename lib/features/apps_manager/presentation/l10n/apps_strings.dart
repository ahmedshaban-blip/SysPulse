import '../../../settings/domain/entities/app_language.dart';
import 'apps_strings_ar.dart';
import 'apps_strings_en.dart';

/// Every word the Apps Manager says, both dialogs included. Templates keep
/// `{app}`, `{n}`, `{code}` and the counters where a value goes.
class AppsStrings {
  const AppsStrings({
    required this.breadcrumb,
    required this.title,
    required this.summary,
    required this.elevatedHint,
    required this.standardHint,
    required this.adminElevated,
    required this.standardUser,
    required this.elevateUac,
    required this.rescan,
    required this.scanning,
    required this.searchHint,
    required this.shortcutHint,
    required this.filterAll,
    required this.filterApplications,
    required this.filterSystem,
    required this.filterStore,
    required this.columnApplication,
    required this.columnType,
    required this.columnSize,
    required this.columnInstalled,
    required this.columnLocation,
    required this.columnActions,
    required this.emptyNoApps,
    required this.emptyFilter,
    required this.badgeCritical,
    required this.badgeSystem,
    required this.badgeStore,
    required this.badgeApp,
    required this.groupGatedSuffix,
    required this.sectionApplications,
    required this.sectionSystem,
    required this.unknownPublisher,
    required this.notReported,
    required this.protectedTooltip,
    required this.protectedBadge,
    required this.uninstall,
    required this.remove,
    required this.installFolder,
    required this.uninstallEntry,
    required this.readFailed,
    required this.elevationCancelled,
    required this.removingTitle,
    required this.removed,
    required this.removedNeedsRestart,
    required this.uninstallerCancelled,
    required this.alreadyGone,
    required this.accessDenied,
    required this.uninstallerMissing,
    required this.cannotRemove,
    required this.uninstallerFailed,
    required this.restoreDaily,
    required this.restoreOff,
    required this.restoreUnconfirmed,
    required this.restoreNeedsAdmin,
    required this.restoreUnavailable,
    required this.protectedApp,
    required this.leftoversNothingDeleted,
    required this.leftoversDeleted,
    required this.nothingLeftBehind,
    required this.leftoverTitle,
    required this.leftoverNotice,
    required this.keepEverything,
    required this.deleteSelected,
    required this.nothingLeftBehindPage,
    required this.removeTitle,
    required this.whatCanBreak,
    required this.whatCanBreakLower,
    required this.shipsWithWindows,
    required this.otherPrograms,
    required this.publisherLabel,
    required this.unknown,
    required this.versionLabel,
    required this.sizeLabel,
    required this.restorePointNote,
    required this.reviewLeftovers,
    required this.understandCheckbox,
    required this.typeToConfirm,
    required this.typeToConfirmHint,
    required this.cancel,
    required this.removePermanently,
    required this.uninstallTitle,
    required this.removalLabel,
    required this.storePackage,
    required this.msiPackage,
    required this.vendorUninstaller,
    required this.storeRemovalNote,
    required this.vendorRemovalNote,
    required this.scopeThisAccount,
    required this.scopeThisAccountDetail,
    required this.scopeAllUsers,
    required this.scopeAllUsersDetail,
    required this.quietRun,
  });

  final String breadcrumb;
  final String title;
  final String summary;
  final String elevatedHint;
  final String standardHint;
  final String adminElevated;
  final String standardUser;
  final String elevateUac;
  final String rescan;
  final String scanning;
  final String searchHint;
  final String shortcutHint;
  final String filterAll;
  final String filterApplications;
  final String filterSystem;
  final String filterStore;
  final String columnApplication;
  final String columnType;
  final String columnSize;
  final String columnInstalled;
  final String columnLocation;
  final String columnActions;
  final String emptyNoApps;
  final String emptyFilter;
  final String badgeCritical;
  final String badgeSystem;
  final String badgeStore;
  final String badgeApp;
  final String groupGatedSuffix;
  final String sectionApplications;
  final String sectionSystem;
  final String unknownPublisher;
  final String notReported;
  final String protectedTooltip;
  final String protectedBadge;
  final String uninstall;
  final String remove;
  final String installFolder;
  final String uninstallEntry;
  final String readFailed;
  final String elevationCancelled;
  final String removingTitle;
  final String removed;
  final String removedNeedsRestart;
  final String uninstallerCancelled;
  final String alreadyGone;
  final String accessDenied;
  final String uninstallerMissing;
  final String cannotRemove;
  final String uninstallerFailed;
  final String restoreDaily;
  final String restoreOff;
  final String restoreUnconfirmed;
  final String restoreNeedsAdmin;
  final String restoreUnavailable;
  final String protectedApp;
  final String leftoversNothingDeleted;
  final String leftoversDeleted;
  final String nothingLeftBehind;
  final String leftoverTitle;
  final String leftoverNotice;
  final String keepEverything;
  final String deleteSelected;
  final String nothingLeftBehindPage;
  final String removeTitle;
  final String whatCanBreak;
  final String whatCanBreakLower;
  final String shipsWithWindows;
  final String otherPrograms;
  final String publisherLabel;
  final String unknown;
  final String versionLabel;
  final String sizeLabel;
  final String restorePointNote;
  final String reviewLeftovers;
  final String understandCheckbox;
  final String typeToConfirm;
  final String typeToConfirmHint;
  final String cancel;
  final String removePermanently;
  final String uninstallTitle;
  final String removalLabel;
  final String storePackage;
  final String msiPackage;
  final String vendorUninstaller;
  final String storeRemovalNote;
  final String vendorRemovalNote;
  final String scopeThisAccount;
  final String scopeThisAccountDetail;
  final String scopeAllUsers;
  final String scopeAllUsersDetail;
  final String quietRun;

  static AppsStrings of(AppLanguage language) {
    switch (language) {
      case AppLanguage.arabic:
        return arabicAppsStrings;
      case AppLanguage.english:
        return englishAppsStrings;
    }
  }
}
