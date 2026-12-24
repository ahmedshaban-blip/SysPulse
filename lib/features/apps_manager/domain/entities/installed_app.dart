import 'package:equatable/equatable.dart';

/// What kind of thing this entry actually is.
enum AppKind {
  /// A normal installed program with an uninstaller.
  application,

  /// An MSIX / Store package.
  storeApp,

  /// A component Windows or another app installed for its own use.
  systemComponent,

  /// A patch or update, not something a person uninstalls.
  update,
}

/// How dangerous removing this entry is, which is what decides the UI.
enum RemovalRisk {
  /// Normal confirmation.
  standard,

  /// Needs elevation but is a normal app.
  elevated,

  /// A system component: typed confirmation, restore point, warnings.
  system,

  /// Never offered. Removing it breaks Windows or the apps that need it.
  blocked,
}

/// One row in the Apps Manager.
class InstalledApp extends Equatable {
  const InstalledApp({
    required this.id,
    required this.displayName,
    required this.publisher,
    required this.version,
    required this.installLocation,
    required this.estimatedBytes,
    required this.kind,
    required this.risk,
    required this.isPerUser,
    this.installedOn,
    this.blockReason,
    this.productCode,
    this.uninstallCommand,
    this.quietUninstallCommand,
    this.packageFullName,
    this.registryPath = '',
  });

  /// Stable identity: the registry key path, or `appx:<package full name>`.
  final String id;
  final String displayName;
  final String publisher;
  final String version;
  final String installLocation;
  final int estimatedBytes;
  final DateTime? installedOn;
  final AppKind kind;
  final RemovalRisk risk;
  final bool isPerUser;
  final String? blockReason;
  final String? productCode;
  final String? uninstallCommand;
  final String? quietUninstallCommand;
  final String? packageFullName;
  final String registryPath;

  bool get isStoreApp => kind == AppKind.storeApp;

  bool get canRemove => risk != RemovalRisk.blocked;

  /// System components and anything signed by Windows need the hard gate.
  bool get needsTypedConfirmation => risk == RemovalRisk.system;

  bool get isSystem =>
      kind == AppKind.systemComponent || kind == AppKind.storeApp;

  String get sizeLabel {
    if (estimatedBytes <= 0) return '—';
    final double mb = estimatedBytes / (1024 * 1024);
    if (mb >= 1024) return '${(mb / 1024).toStringAsFixed(2)} GB';
    return '${mb.round()} MB';
  }

  String get installedLabel {
    final DateTime? date = installedOn;
    if (date == null) return '—';
    const List<String> months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day.toString().padLeft(2, '0')} '
        '${months[date.month - 1]} ${date.year}';
  }

  @override
  List<Object?> get props => <Object?>[
        id,
        displayName,
        publisher,
        version,
        installLocation,
        estimatedBytes,
        installedOn,
        kind,
        risk,
        isPerUser,
        blockReason,
        productCode,
        uninstallCommand,
        quietUninstallCommand,
        packageFullName,
        registryPath,
      ];
}
