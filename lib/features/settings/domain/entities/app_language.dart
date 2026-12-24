/// The two languages the settings screen ships with.
enum AppLanguage {
  english('en'),
  arabic('ar');

  const AppLanguage(this.code);

  /// The locale code, as Flutter and `SharedPreferences` know it.
  final String code;

  /// Reads a stored code. Anything unrecognised is English, so a hand-edited
  /// or older value never leaves the app with no words.
  static AppLanguage fromCode(String? code) {
    if (code == null) return AppLanguage.english;
    final String trimmed = code.trim().toLowerCase();
    for (final AppLanguage language in AppLanguage.values) {
      if (language.code == trimmed) return language;
    }
    return AppLanguage.english;
  }
}
