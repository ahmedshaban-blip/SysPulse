import 'package:equatable/equatable.dart';

import '../../domain/entities/advanced_settings.dart';
import '../../domain/entities/data_settings.dart';
import '../../domain/entities/general_settings.dart';
import '../../domain/entities/maintenance_settings.dart';
import '../../domain/entities/monitoring_settings.dart';
import '../../domain/entities/notification_settings.dart';
import '../../domain/entities/safety_settings.dart';
import '../../domain/entities/settings_snapshot.dart';

class SettingsState extends Equatable {
  const SettingsState({
    this.snapshot = const SettingsSnapshot(),
    this.isLoaded = false,
    this.statusMessage,
    this.logPath = '',
    this.exportedDocument,
    this.exportedLogPath,
  });

  final SettingsSnapshot snapshot;
  final bool isLoaded;

  /// One line the screen shows after an action: what happened, or what Windows
  /// refused. Never an error the user has to dismiss.
  final String? statusMessage;

  /// Where the log files live, as the Advanced section prints it.
  final String logPath;

  /// The last settings document exported, kept so the screen can show it.
  final String? exportedDocument;

  /// The full path of the last log export, so the screen can offer to copy it
  /// or show the file in its folder.
  final String? exportedLogPath;

  GeneralSettings get general => snapshot.general;
  MonitoringSettings get monitoring => snapshot.monitoring;
  SafetySettings get safety => snapshot.safety;
  NotificationSettings get notifications => snapshot.notifications;
  DataSettings get data => snapshot.data;
  AdvancedSettings get advanced => snapshot.advanced;
  MaintenanceSettings get maintenance => snapshot.maintenance;

  SettingsState copyWith({
    SettingsSnapshot? snapshot,
    bool? isLoaded,
    String? statusMessage,
    String? logPath,
    String? exportedDocument,
    String? exportedLogPath,
    bool clearStatus = false,
    bool clearExportedDocument = false,
    bool clearExportedLogPath = false,
  }) {
    return SettingsState(
      snapshot: snapshot ?? this.snapshot,
      isLoaded: isLoaded ?? this.isLoaded,
      statusMessage: clearStatus ? null : (statusMessage ?? this.statusMessage),
      logPath: logPath ?? this.logPath,
      exportedDocument: clearExportedDocument
          ? null
          : (exportedDocument ?? this.exportedDocument),
      exportedLogPath: clearExportedLogPath
          ? null
          : (exportedLogPath ?? this.exportedLogPath),
    );
  }

  @override
  List<Object?> get props =>
      <Object?>[
        snapshot,
        isLoaded,
        statusMessage,
        logPath,
        exportedDocument,
        exportedLogPath,
      ];
}
