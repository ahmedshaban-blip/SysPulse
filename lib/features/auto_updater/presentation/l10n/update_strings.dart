import '../../../settings/domain/entities/app_language.dart';
import 'update_strings_ar.dart';
import 'update_strings_en.dart';

/// Every word the update dialog says.
class UpdateStrings {
  const UpdateStrings({
    required this.availableTitle,
    required this.notNow,
    required this.whatsNew,
    required this.noInstaller,
    required this.later,
    required this.skipVersion,
    required this.download,
    required this.noNotes,
    required this.runningVersion,
    required this.newVersion,
    required this.openReleasePage,
    required this.browserBlocked,
    required this.downloadFailed,
  });

  final String availableTitle;
  final String notNow;
  final String whatsNew;
  final String noInstaller;
  final String later;
  final String skipVersion;
  final String download;
  final String noNotes;

  /// `{version}` is the build the user is running.
  final String runningVersion;

  /// `{version}` is the build on GitHub.
  final String newVersion;
  final String openReleasePage;

  /// `{error}` is what went wrong.
  final String browserBlocked;
  final String downloadFailed;

  static UpdateStrings of(AppLanguage language) {
    switch (language) {
      case AppLanguage.arabic:
        return arabicUpdateStrings;
      case AppLanguage.english:
        return englishUpdateStrings;
    }
  }
}
