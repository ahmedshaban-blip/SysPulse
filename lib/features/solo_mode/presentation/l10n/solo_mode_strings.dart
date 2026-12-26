import '../../../settings/domain/entities/app_language.dart';
import 'solo_mode_strings_ar.dart';
import 'solo_mode_strings_en.dart';

/// Every word Solo Mode says, in both languages. Templates keep `{n}` where a
/// number goes so the Arabic word order is the translator's.
class SoloModeStrings {
  const SoloModeStrings({
    required this.title,
    required this.subtitle,
    required this.start,
    required this.refresh,
    required this.restoreFrozen,
    required this.activePillTitle,
    required this.activePillCounts,
    required this.stopSolo,
    required this.searchHint,
    required this.noMatches,
    required this.startFailed,
    required this.nothingToFreeze,
    required this.planLine,
    required this.countsLine,
    required this.closeDialogTitle,
    required this.closeDialogBody,
    required this.closeDialogCancel,
    required this.closeDialogConfirm,
    required this.nothingWouldClose,
    required this.confirmLine,
    required this.closedLine,
    required this.frozenLine,
    required this.restoredLine,
    required this.refusedSuffix,
    required this.freezeNote,
    required this.closeNote,
    required this.protectedNote,
    required this.protectedReason,
    required this.selfReason,
    required this.systemReason,
  });

  final String title;
  final String subtitle;
  final String start;
  final String refresh;

  /// `{n}` is how many processes are frozen.
  final String restoreFrozen;

  /// The always-visible indicator: a title and the counts behind it.
  final String activePillTitle;
  final String activePillCounts;
  final String stopSolo;

  /// Finding an app in the list without scrolling it.
  final String searchHint;
  final String noMatches;

  /// Said when the machine could not be read: the buttons come back and the
  /// reason is on screen.
  final String startFailed;

  /// Said when a freeze run had no valid target at all, instead of claiming a
  /// session that froze nothing.
  final String nothingToFreeze;

  /// What Start would do, before it is pressed. {n} apps, {action} the mode.
  final String planLine;

  /// `{kept}`, `{frozen}`, `{closed}`.
  final String countsLine;

  final String closeDialogTitle;

  /// `{apps}` and `{processes}`.
  final String closeDialogBody;
  final String closeDialogCancel;
  final String closeDialogConfirm;

  final String nothingWouldClose;

  /// `{apps}` and `{processes}`.
  final String confirmLine;

  /// `{n}` is how many apps were closed.
  final String closedLine;

  /// `{frozen}` and `{kept}`.
  final String frozenLine;

  /// `{n}` is how many apps were put back.
  final String restoredLine;

  /// `{names}` is the list Windows refused.
  final String refusedSuffix;

  /// `{name}` is the executable.
  final String freezeNote;
  final String closeNote;
  final String protectedNote;
  final String protectedReason;
  final String selfReason;
  final String systemReason;

  static SoloModeStrings of(AppLanguage language) {
    switch (language) {
      case AppLanguage.arabic:
        return arabicSoloModeStrings;
      case AppLanguage.english:
        return englishSoloModeStrings;
    }
  }
}
