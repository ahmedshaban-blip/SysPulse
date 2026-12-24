import '../../../settings/domain/entities/app_language.dart';
import 'windows_update_strings_ar.dart';
import 'windows_update_strings_en.dart';

/// Every word the Windows Update section says. Templates keep `{n}` and
/// `{date}` where a value goes, so the Arabic sentence decides the order.
class WindowsUpdateStrings {
  const WindowsUpdateStrings({
    required this.title,
    required this.pause,
    required this.disable,
    required this.restore,
    required this.oneWeek,
    required this.weeks,
    required this.pauseCopy,
    required this.disableCopy,
    required this.activeLine,
    required this.pausedLine,
    required this.partialLine,
    required this.disabledLine,
    required this.adminNeeded,
    required this.pausedStatus,
    required this.partialStatus,
    required this.disabledStatus,
    required this.restoredStatus,
    required this.nothingToRestore,
    required this.refused,
  });

  final String title;
  final String pause;
  final String disable;
  final String restore;
  final String oneWeek;

  /// `{n}` is the number of weeks.
  final String weeks;
  final String pauseCopy;
  final String disableCopy;
  final String activeLine;

  /// `{date}` is the day the pause ends.
  final String pausedLine;

  /// `{date}` is the day the services were stopped.
  /// `{changed}`, `{total}` and `{names}`.
  final String partialLine;
  final String disabledLine;
  final String adminNeeded;

  /// `{date}` is the day the pause ends.
  final String pausedStatus;

  /// `{changed}`, `{total}` and `{names}`.
  final String partialStatus;
  final String disabledStatus;
  final String restoredStatus;
  final String nothingToRestore;

  /// `{names}` is the list Windows refused.
  final String refused;

  static WindowsUpdateStrings of(AppLanguage language) {
    switch (language) {
      case AppLanguage.arabic:
        return arabicWindowsUpdateStrings;
      case AppLanguage.english:
        return englishWindowsUpdateStrings;
    }
  }
}
