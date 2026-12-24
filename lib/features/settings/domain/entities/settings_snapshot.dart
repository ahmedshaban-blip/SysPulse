import 'package:equatable/equatable.dart';

import 'advanced_settings.dart';
import 'data_settings.dart';
import 'general_settings.dart';
import 'monitoring_settings.dart';
import 'notification_settings.dart';
import 'safety_settings.dart';

/// Everything the settings screen owns, in one value.
class SettingsSnapshot extends Equatable {
  const SettingsSnapshot({
    this.general = const GeneralSettings(),
    this.monitoring = const MonitoringSettings(),
    this.safety = const SafetySettings(),
    this.notifications = const NotificationSettings(),
    this.data = const DataSettings(),
    this.advanced = const AdvancedSettings(),
  });

  final GeneralSettings general;
  final MonitoringSettings monitoring;
  final SafetySettings safety;
  final NotificationSettings notifications;
  final DataSettings data;
  final AdvancedSettings advanced;

  SettingsSnapshot copyWith({
    GeneralSettings? general,
    MonitoringSettings? monitoring,
    SafetySettings? safety,
    NotificationSettings? notifications,
    DataSettings? data,
    AdvancedSettings? advanced,
  }) {
    return SettingsSnapshot(
      general: general ?? this.general,
      monitoring: monitoring ?? this.monitoring,
      safety: safety ?? this.safety,
      notifications: notifications ?? this.notifications,
      data: data ?? this.data,
      advanced: advanced ?? this.advanced,
    );
  }

  @override
  List<Object?> get props =>
      <Object?>[general, monitoring, safety, notifications, data, advanced];
}
