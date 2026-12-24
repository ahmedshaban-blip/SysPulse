import 'apps_strings.dart';

const AppsStrings englishAppsStrings = AppsStrings(
  breadcrumb: "SYSTEM CATALOG · APPS",
  title: "Apps Manager",
  summary:
      "{entries} entries · {size} on disk · {system} system components · {protected} protected",
  elevatedHint: "SysPulse is running with an elevated token.",
  standardHint: "Removing machine-wide apps needs elevation.",
  adminElevated: "ADMIN ELEVATED",
  standardUser: "STANDARD USER",
  elevateUac: "Elevate (UAC)",
  rescan: "Rescan",
  scanning: "Scanning…",
  searchHint: "Search app, publisher or install path",
  shortcutHint: "Ctrl K",
  filterAll: "All",
  filterApplications: "Applications",
  filterSystem: "System",
  filterStore: "Store",
  columnApplication: "APPLICATION",
  columnType: "TYPE",
  columnSize: "SIZE",
  columnInstalled: "INSTALLED",
  columnLocation: "LOCATION",
  columnActions: "ACTIONS",
  emptyNoApps:
      "Nothing found. Rescan, or check that SysPulse can read the uninstall keys.",
  emptyFilter: "No app matches this search or filter.",
  badgeCritical: "CRITICAL",
  badgeSystem: "SYSTEM",
  badgeStore: "STORE",
  badgeApp: "APP",
  groupGatedSuffix: "· marked by Windows, removal is gated",
  sectionApplications: "APPLICATIONS",
  sectionSystem: "SYSTEM COMPONENTS",
  unknownPublisher: "Unknown publisher",
  notReported: "Not reported",
  protectedTooltip: "SysPulse will not remove this.",
  protectedBadge: "Protected",
  uninstall: "Uninstall",
  remove: "Remove",
  installFolder: 'Install folder',
  uninstallEntry: 'Uninstall entry',
  readFailed: "Could not read the installed apps. {error}",
  elevationCancelled:
      "UAC elevation was cancelled, so system changes stay locked.",
  removingTitle: "SysPulse: removing {app}",
  removed: "Removed \"{app}\".",
  removedNeedsRestart:
      "Removed \"{app}\". Windows asks for a restart to finish.",
  uninstallerCancelled:
      "The uninstaller was cancelled, so \"{app}\" is still installed.",
  alreadyGone: "\"{app}\" was already gone. The entry has been cleaned up.",
  accessDenied:
      "Windows denied the removal. Elevate SysPulse with UAC and try again.",
  uninstallerMissing: "The uninstaller for \"{app}\" could not be found.",
  cannotRemove: "SysPulse cannot remove \"{app}\".",
  uninstallerFailed: "The uninstaller failed (code {code}).",
  restoreDaily:
      "Windows did not create a new restore point, so nothing was removed. Windows allows one restore point per day; try again after that window, or check System Protection in Windows.",
  restoreOff:
      "System Protection is off, so no restore point could be created. Nothing was removed. Turn System Protection on in Windows and try again.",
  restoreUnconfirmed:
      "SysPulse could not confirm that a restore point exists, so nothing was removed. Check System Protection in Windows and try again.",
  restoreNeedsAdmin:
      "Creating a restore point needs administrator rights. Elevate SysPulse and try again.",
  restoreUnavailable:
      "Restore points are not available on this machine, so nothing was removed.",
  protectedApp: "\"{app}\" is protected. {reason}",
  leftoversNothingDeleted:
      "Nothing was deleted. Check the paths and try again.",
  leftoversDeleted: "Deleted {count} leftover items.",
  nothingLeftBehind: "Nothing left behind for \"{app}\".",
  leftoverTitle: "Left behind by {app}",
  leftoverNotice:
      "Nothing here is deleted automatically. Untick anything you want to keep.",
  keepEverything: "Keep everything",
  deleteSelected: "Delete {n} selected",
  nothingLeftBehindPage: "Nothing left behind by {app}.",
  removeTitle: "Remove {app}?",
  whatCanBreak: "WHAT THIS CAN BREAK",
  whatCanBreakLower: "what this can break",
  shipsWithWindows:
      "This package ships with Windows. Removing it can take a shell feature or the Store with it.",
  otherPrograms:
      "Other programs can stop launching if they depend on this component. Windows does not put it back by itself.",
  publisherLabel: "PUBLISHER",
  unknown: "Unknown",
  versionLabel: "VERSION",
  sizeLabel: "SIZE",
  restorePointNote:
      "A restore point is created and confirmed to exist before anything is removed. If Windows does not create one, nothing happens.",
  reviewLeftovers: "Review leftover files and registry keys afterwards",
  understandCheckbox:
      "I understand this component belongs to Windows and removing it can break it.",
  typeToConfirm: "Type the name to confirm: {app}",
  typeToConfirmHint: "Type the name to confirm",
  cancel: "Cancel",
  removePermanently: "Remove permanently",
  uninstallTitle: "Uninstall {app}?",
  removalLabel: "REMOVAL",
  storePackage: "Store package (Remove-AppxPackage)",
  msiPackage: "MSI · {code}",
  vendorUninstaller: "Vendor uninstaller",
  storeRemovalNote:
      "The package is removed from this PC. Your files in the app account stay untouched, and the Store can install it again.",
  vendorRemovalNote:
      "This runs the vendor uninstaller. Anything it leaves behind can be reviewed afterwards.",
  scopeThisAccount: "This Windows account only",
  scopeThisAccountDetail: "No elevation needed.",
  scopeAllUsers: "All users on this PC",
  scopeAllUsersDetail:
      "Needs administrator rights. Other people lose the app too.",
  quietRun: "Run it quietly where the installer allows it",
);
