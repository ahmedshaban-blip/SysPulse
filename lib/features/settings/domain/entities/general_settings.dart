import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

import 'app_language.dart';

class GeneralSettings extends Equatable {
  const GeneralSettings({
    this.launchWithWindows = false,
    this.startMinimized = false,
    this.singleInstance = true,
    this.checkForUpdates = true,
    this.language = AppLanguage.english,
    this.themeMode = ThemeMode.dark,
  });

  final bool launchWithWindows;
  final bool startMinimized;
  final bool singleInstance;
  final bool checkForUpdates;
  final AppLanguage language;
  final ThemeMode themeMode;

  GeneralSettings copyWith({
    bool? launchWithWindows,
    bool? startMinimized,
    bool? singleInstance,
    bool? checkForUpdates,
    AppLanguage? language,
    ThemeMode? themeMode,
  }) {
    return GeneralSettings(
      launchWithWindows: launchWithWindows ?? this.launchWithWindows,
      startMinimized: startMinimized ?? this.startMinimized,
      singleInstance: singleInstance ?? this.singleInstance,
      checkForUpdates: checkForUpdates ?? this.checkForUpdates,
      language: language ?? this.language,
      themeMode: themeMode ?? this.themeMode,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        launchWithWindows,
        startMinimized,
        singleInstance,
        checkForUpdates,
        language,
        themeMode,
      ];
}
