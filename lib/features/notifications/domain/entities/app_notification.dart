import 'package:equatable/equatable.dart';

/// What a notification is about.
enum AppNotificationKind { heavyApp, dailySummary }

/// One notification, ready for the Windows toast surface.
class AppNotification extends Equatable {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.executableName,
  });

  final int id;
  final AppNotificationKind kind;
  final String title;
  final String body;
  final String executableName;

  @override
  List<Object?> get props => <Object?>[id, kind, title, body, executableName];
}
