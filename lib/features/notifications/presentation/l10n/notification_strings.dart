import '../../../settings/domain/entities/app_language.dart';
import 'notification_strings_ar.dart';
import 'notification_strings_en.dart';

/// Every word a notification says, in both languages. The app name is a value,
/// not copy, so it stays as Windows spells it.
class NotificationStrings {
  const NotificationStrings({
    required this.heavyTitle,
    required this.heavyBody,
    required this.summaryTitle,
    required this.summaryLine,
    required this.killed,
    required this.killFailed,
    required this.protectedApp,
  });

  /// `{app}`.
  final String heavyTitle;

  /// `{cpu}` and `{memory}`.
  final String heavyBody;
  final String summaryTitle;

  /// `{app}`, `{cpu}` and `{memory}`.
  final String summaryLine;

  /// `{app}`.
  final String killed;
  final String killFailed;
  final String protectedApp;

  static NotificationStrings of(AppLanguage language) {
    switch (language) {
      case AppLanguage.arabic:
        return arabicNotificationStrings;
      case AppLanguage.english:
        return englishNotificationStrings;
    }
  }
}
