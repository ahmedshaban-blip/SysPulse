import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/notifications/data/overlay_notification_sink.dart';
import '../../features/notifications/data/shared_prefs_heavy_event_log.dart';
import '../../features/notifications/data/win32_notification_process_actions.dart';
import '../../features/notifications/domain/entities/heavy_thresholds.dart';
import '../../features/notifications/domain/entities/quiet_hours.dart';
import '../../features/notifications/domain/repositories/heavy_event_log.dart';
import '../../features/notifications/domain/repositories/notification_process_actions.dart';
import '../../features/notifications/domain/repositories/notification_sink.dart';
import '../../features/notifications/presentation/cubit/notification_cubit.dart';
import '../../features/settings/presentation/cubit/settings_cubit.dart';
import '../windows/win32_process_service.dart';

/// The notification feature on the real machine: the toast SysPulse already
/// draws, the record on disk, and the taskkill engine behind the same
/// whitelist. The settings are read on every poll, so a change in the
/// Monitoring or Notifications section takes effect immediately.
void registerNotificationDependencies(GetIt sl) {
  sl.registerLazySingleton<NotificationSink>(() => OverlayNotificationSink());
  sl.registerLazySingleton<HeavyEventLog>(
    () => SharedPrefsHeavyEventLog(sl<SharedPreferences>()),
  );
  sl.registerLazySingleton<NotificationProcessActions>(
    () => Win32NotificationProcessActions(
      processService: sl<Win32ProcessService>(),
    ),
  );
  sl.registerLazySingleton<NotificationCubit>(
    () => NotificationCubit(
      sink: sl<NotificationSink>(),
      log: sl<HeavyEventLog>(),
      actions: sl<NotificationProcessActions>(),
      thresholds: () {
        final monitoring = sl<SettingsCubit>().state.monitoring;
        return HeavyThresholds(
          cpuPercent: monitoring.heavyCpuPercent,
          memoryMb: monitoring.heavyMemoryMb,
        );
      },
      quietHours: () {
        final notifications = sl<SettingsCubit>().state.notifications;
        return QuietHours(
          enabled: notifications.quietHoursEnabled,
          startMinutes: notifications.quietHoursStartMinutes,
          endMinutes: notifications.quietHoursEndMinutes,
        );
      },
      language: () => sl<SettingsCubit>().state.general.language,
      now: DateTime.now,
    ),
  );
}
