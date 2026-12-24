import '../entities/app_notification.dart';

/// The toast surface. Whatever the platform needs, this is the only way in.
abstract class NotificationSink {
  Future<void> show(AppNotification notification);
  Future<void> cancel(int id);
}
