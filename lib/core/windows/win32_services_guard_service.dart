import 'dart:convert';
import 'dart:io';

import 'package:equatable/equatable.dart';

enum ServiceGuardCategory { telemetry, updater, optionalWindows, thirdParty }

class WindowsServiceEntry extends Equatable {
  const WindowsServiceEntry({
    required this.serviceName,
    required this.displayName,
    required this.state, // Running | Stopped
    required this.startMode, // Auto | Manual | Disabled
    required this.pathName,
    required this.category,
  });

  final String serviceName;
  final String displayName;
  final String state;
  final String startMode;
  final String pathName;
  final ServiceGuardCategory category;

  bool get isRunning => state.toLowerCase() == 'running';

  @override
  List<Object?> get props => <Object?>[
        serviceName,
        displayName,
        state,
        startMode,
        pathName,
        category,
      ];
}

/// Safe Windows Services Guard.
/// Enumerates non-critical background services (Telemetry, Third-Party Updaters,
/// Optional Windows Bloat) while strictly excluding critical Windows kernel,
/// networking, security, audio, and boot services so users can never break Windows.
class Win32ServicesGuardService {
  static const Set<String> _telemetryServices = <String>{
    'diagtrack',
    'dmwappushservice',
    'werSvc',
    'wersvc',
    'mapsbroker',
    'lfsvc',
    'retaildemo',
    'diagnosticshub.standardcollector.service',
    'wisvc',
  };

  static const Set<String> _optionalWindowsServices = <String>{
    'sysmain',
    'wsearch',
    'fax',
    'spooler',
    'xblauthmanager',
    'xblgamesave',
    'xboxgipsvc',
    'xboxnetapisvc',
    'bthserv',
    'wpcmon',
    'remoteregistry',
    'termservice',
    'tabletinputservice',
    'touchkeyboardandhandwritingpanelservice',
    'phoneSvc',
    'phonesvc',
    'wisvc',
  };

  static const Set<String> _criticalProtectedServices = <String>{
    'rpcss',
    'rpceptmapper',
    'dcomlaunch',
    'lsm',
    'samss',
    'wininit',
    'winlogon',
    'eventlog',
    'plugplay',
    'power',
    'profsvc',
    'brokerinfrastructure',
    'systemeventsbroker',
    'timebrokersvc',
    'coremessagingregistrar',
    'dhcp',
    'dnscache',
    'nsi',
    'netprofm',
    'nlasvc',
    'wlansvc',
    'lanmanworkstation',
    'lanmanserver',
    'bfe',
    'mpssvc',
    'windefend',
    'wdnisSvc',
    'wdnissvc',
    'securityhealthservice',
    'wscsvc',
    'audiosrv',
    'audioendpointbuilder',
    'cryptsvc',
    'keyiso',
    'vaultsvc',
    'gpsvc',
    'schedule',
    'stateRepository',
    'staterepository',
    'userManager',
    'usermanager',
    'themes',
    'uxsms',
    'dwm',
    'winmgmt',
    'wuauserv',
    'bits',
    'trustedinstaller',
    'msiserver',
    'vds',
    'vss',
    'shellhwdetection',
    'sens',
    'eventSystem',
    'eventsystem',
    'comsysapp',
    'iphlpsvc',
    'netman',
    'fdrespub',
    'ssdpsrv',
  };

  Future<List<WindowsServiceEntry>> listSafeServices() async {
    if (!Platform.isWindows) return <WindowsServiceEntry>[];

    try {
      const script =
          r'Get-CimInstance Win32_Service | Select-Object Name,DisplayName,State,StartMode,PathName | ConvertTo-Json -Compress';
      final result = await Process.run(
        'powershell',
        const <String>[
          '-NoProfile',
          '-NonInteractive',
          '-WindowStyle',
          'Hidden',
          '-Command',
          script,
        ],
        runInShell: false,
      );

      if (result.exitCode != 0) return <WindowsServiceEntry>[];
      final raw = result.stdout.toString().trim();
      if (raw.isEmpty) return <WindowsServiceEntry>[];

      final decoded = jsonDecode(raw);
      final list = decoded is List<dynamic> ? decoded : <dynamic>[decoded];

      final services = <WindowsServiceEntry>[];
      for (final item in list) {
        if (item is! Map<String, dynamic>) continue;
        final name = (item['Name'] as String? ?? '').trim();
        final display = (item['DisplayName'] as String? ?? name).trim();
        final state = (item['State'] as String? ?? 'Stopped').trim();
        final startMode = (item['StartMode'] as String? ?? 'Manual').trim();
        final pathName = (item['PathName'] as String? ?? '').trim();

        if (name.isEmpty) continue;
        final lowerName = name.toLowerCase();
        final lowerDisplay = display.toLowerCase();
        final lowerPath = pathName.toLowerCase();

        // Exclude critical OS services & per-user session services (e.g. *_12a4f)
        if (_criticalProtectedServices.contains(lowerName)) continue;
        if (RegExp(r'_[0-9a-f]{4,}$').hasMatch(lowerName)) continue;

        final category = _classifyService(lowerName, lowerDisplay, lowerPath);
        if (category == null) continue;

        services.add(
          WindowsServiceEntry(
            serviceName: name,
            displayName: display,
            state: state,
            startMode: startMode,
            pathName: pathName,
            category: category,
          ),
        );
      }

      // Sort: Telemetry & Updaters first, then Running, then alphabetical
      services.sort((a, b) {
        final catCmp = a.category.index.compareTo(b.category.index);
        if (catCmp != 0) return catCmp;
        final runCmp = (b.isRunning ? 1 : 0).compareTo(a.isRunning ? 1 : 0);
        if (runCmp != 0) return runCmp;
        return a.displayName.toLowerCase().compareTo(
              b.displayName.toLowerCase(),
            );
      });

      return services;
    } catch (_) {
      return <WindowsServiceEntry>[];
    }
  }

  Future<bool> startService(String serviceName) async {
    if (!Platform.isWindows || _isProtected(serviceName)) return false;
    final res = await Process.run(
      'sc',
      <String>['start', serviceName],
      runInShell: false,
    );
    return res.exitCode == 0;
  }

  Future<bool> stopService(String serviceName) async {
    if (!Platform.isWindows || _isProtected(serviceName)) return false;
    final res = await Process.run(
      'sc',
      <String>['stop', serviceName],
      runInShell: false,
    );
    return res.exitCode == 0;
  }

  /// Sets Windows service startup type: `demand` (Manual), `disabled`, or `auto`.
  Future<bool> setStartMode(String serviceName, String mode) async {
    if (!Platform.isWindows || _isProtected(serviceName)) return false;
    final scMode = switch (mode.toLowerCase()) {
      'manual' || 'demand' => 'demand',
      'disabled' => 'disabled',
      'auto' || 'automatic' => 'auto',
      _ => 'demand',
    };
    // Note: sc config strictly requires a space after `start=`
    final res = await Process.run(
      'sc',
      <String>['config', serviceName, 'start=', scMode],
      runInShell: false,
    );
    return res.exitCode == 0;
  }

  bool _isProtected(String serviceName) {
    return _criticalProtectedServices.contains(serviceName.toLowerCase());
  }

  ServiceGuardCategory? _classifyService(
    String lowerName,
    String lowerDisplay,
    String lowerPath,
  ) {
    if (_telemetryServices.contains(lowerName) ||
        lowerDisplay.contains('telemetry') ||
        lowerDisplay.contains('diagnostic')) {
      return ServiceGuardCategory.telemetry;
    }
    if (lowerName.contains('update') ||
        lowerDisplay.contains('update') ||
        lowerDisplay.contains('elevation') ||
        lowerName.contains('gupdate') ||
        lowerName.contains('brave') ||
        lowerName.contains('edgeupdate') ||
        lowerName.contains('adobearm')) {
      return ServiceGuardCategory.updater;
    }
    if (_optionalWindowsServices.contains(lowerName)) {
      return ServiceGuardCategory.optionalWindows;
    }
    // Include non-system third-party services outside C:\Windows\System32
    final isSystem32 = lowerPath.contains(r'\windows\system32\') ||
        lowerPath.contains(r'\windows\syswow64\');
    if (lowerPath.isNotEmpty && !isSystem32) {
      return ServiceGuardCategory.thirdParty;
    }
    return null;
  }
}
