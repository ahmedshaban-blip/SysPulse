import 'package:equatable/equatable.dart';

import '../../domain/entities/installed_app.dart';
import '../l10n/apps_strings_en.dart';

/// A block of rows: the applications, or the components Windows owns.
class AppSection extends Equatable {
  const AppSection({
    required this.apps,
    required this.isSystem,
  });

  final List<InstalledApp> apps;
  final bool isSystem;

  /// The English label, kept as the stable key the state tests assert; the
  /// view reads the live language from the strings table instead.
  String get title => isSystem
      ? englishAppsStrings.sectionSystem
      : englishAppsStrings.sectionApplications;

  @override
  List<Object?> get props => <Object?>[title, apps, isSystem];
}
