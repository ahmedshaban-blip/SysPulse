import '../../../settings/domain/entities/app_language.dart';
import 'blocker_strings_ar.dart';
import 'blocker_strings_en.dart';

/// Every word the App Blocker says.
class BlockerStrings {
  const BlockerStrings({
    required this.engineTitle,
    required this.watchdogTitle,
    required this.exeHint,
    required this.ifeoLock,
    required this.freezeApp,
    required this.frozenTitle,
    required this.frozenEmpty,
    required this.blockedCount,
    required this.ifeoLocked,
    required this.watchdogActive,
    required this.toggleIfeo,
    required this.unblockApp,
    required this.logsTitle,
    required this.logsEmpty,
    required this.logLine,
    required this.startupTitle,
    required this.refreshStartup,
    required this.added,
    required this.unblocked,
    required this.ifeoNeedsAdmin,
    required this.ifeoOn,
    required this.ifeoOff,
    required this.watchdogOn,
    required this.watchdogOff,
    required this.enabled,
    required this.disabled,
    required this.startupToggled,
    required this.startupGuardNote,
    required this.startupChangeFailed,
  });

  final String engineTitle;
  final String watchdogTitle;
  final String exeHint;
  final String ifeoLock;
  final String freezeApp;
  final String frozenTitle;
  final String frozenEmpty;
  final String blockedCount;
  final String ifeoLocked;
  final String watchdogActive;
  final String toggleIfeo;
  final String unblockApp;
  final String logsTitle;
  final String logsEmpty;
  final String logLine;
  final String startupTitle;
  final String refreshStartup;
  final String added;
  final String unblocked;
  final String ifeoNeedsAdmin;
  final String ifeoOn;
  final String ifeoOff;
  final String watchdogOn;
  final String watchdogOff;
  final String enabled;
  final String disabled;

  /// `{state}`, `{name}` and `{source}`.
  final String startupToggled;
  final String startupGuardNote;
  final String startupChangeFailed;

  static BlockerStrings of(AppLanguage language) {
    switch (language) {
      case AppLanguage.arabic:
        return arabicBlockerStrings;
      case AppLanguage.english:
        return englishBlockerStrings;
    }
  }
}
