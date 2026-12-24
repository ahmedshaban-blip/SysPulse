import '../../../core/windows/native_windows_surfaces_bridge.dart';
import '../domain/entities/app_notification.dart';
import '../domain/repositories/notification_sink.dart';

/// The Windows toast surface SysPulse already has: the floating widget's own
/// toast, drawn by the native overlay. No second notification stack.
class OverlayNotificationSink implements NotificationSink {
  OverlayNotificationSink({NativeWindowsSurfacesBridge? bridge})
      : _bridge = bridge ?? NativeWindowsSurfacesBridge();

  final NativeWindowsSurfacesBridge _bridge;

  @override
  Future<void> show(AppNotification notification) async {
    _bridge.showOverlayToast('${notification.title}\n${notification.body}');
  }

  /// The overlay toast dismisses itself, so there is nothing to cancel.
  @override
  Future<void> cancel(int id) async {}
}
