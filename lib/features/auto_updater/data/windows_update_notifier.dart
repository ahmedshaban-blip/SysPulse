import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../domain/repositories/update_notifier.dart';

/// A real Windows toast through flutter_local_notifications.
///
/// The app is unpackaged, so Windows needs an AppUserModelID and a stable GUID
/// before it will show a toast from it; both are constants here, and the
/// installer's shortcut carries the same AUMID.
class WindowsUpdateNotifier implements UpdateNotifier {
  WindowsUpdateNotifier({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  /// One toast at a time: a second release replaces the first.
  static const int _notificationId = 1503;
  static const String _payload = 'update-available';
  static const String _appUserModelId = 'Quvlox.SysPulse';
  static const String _guid = '0f6d2f5c-8a41-4c9e-9f2b-1d7c3a6e5b90';

  bool _ready = false;
  void Function()? _onOpen;

  Future<void> _ensureReady() async {
    if (_ready) return;
    const WindowsInitializationSettings windows = WindowsInitializationSettings(
      appName: 'SysPulse',
      appUserModelId: _appUserModelId,
      guid: _guid,
      groupName: 'updates',
    );
    await _plugin.initialize(
      settings: const InitializationSettings(windows: windows),
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        if (response.payload == _payload) _onOpen?.call();
      },
    );
    _ready = true;
  }

  @override
  Future<void> showUpdateReady({
    required String title,
    required String body,
    required void Function() onOpen,
  }) async {
    if (!Platform.isWindows) return;
    _onOpen = onOpen;
    await _ensureReady();
    await _plugin.show(
      id: _notificationId,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        windows: WindowsNotificationDetails(),
      ),
      payload: _payload,
    );
  }
}
