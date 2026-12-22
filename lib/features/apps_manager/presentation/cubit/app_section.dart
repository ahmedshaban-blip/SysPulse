import 'package:equatable/equatable.dart';

import '../../domain/entities/installed_app.dart';

/// A titled block of rows: APPLICATIONS or SYSTEM COMPONENTS.
class AppSection extends Equatable {
  const AppSection({
    required this.title,
    required this.apps,
    required this.isSystem,
  });

  final String title;
  final List<InstalledApp> apps;
  final bool isSystem;

  @override
  List<Object?> get props => <Object?>[title, apps, isSystem];
}
