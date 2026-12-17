import 'dart:convert';
import 'dart:io';

import 'package:equatable/equatable.dart';

import 'protected_system_whitelist.dart';
import 'win32_process_service.dart';

class PortConnectionEntry extends Equatable {
  const PortConnectionEntry({
    required this.protocol,
    required this.localAddress,
    required this.localPort,
    required this.remoteAddress,
    required this.state,
    required this.pid,
    required this.executableName,
    required this.displayName,
    required this.isProtected,
    required this.isCommonDevPort,
  });

  final String protocol; // TCP | UDP
  final String localAddress;
  final int localPort;
  final String remoteAddress;
  final String state; // LISTENING | ESTABLISHED | TIME_WAIT | UDP
  final int pid;
  final String executableName;
  final String displayName;
  final bool isProtected;
  final bool isCommonDevPort;

  bool get isListening => state == 'LISTENING' || protocol == 'UDP';
  bool get isEstablished => state == 'ESTABLISHED';

  @override
  List<Object?> get props => <Object?>[
        protocol,
        localAddress,
        localPort,
        remoteAddress,
        state,
        pid,
        executableName,
        displayName,
        isProtected,
        isCommonDevPort,
      ];
}

/// Real-time Windows Port & Network Connection Inspector (`netstat -ano` joined
/// with live Win32 Toolhelp32 process metadata). Highlights local dev server
/// ports (`3000`, `5173`, `8080`, `8000`, `5432`, etc.) and active network apps.
class Win32PortMonitorService {
  Win32PortMonitorService({required Win32ProcessService processService})
      : _processService = processService;

  final Win32ProcessService _processService;

  static const Set<int> _commonDevPorts = <int>{
    80,
    443,
    3000,
    3001,
    3306,
    4000,
    4200,
    5000,
    5173,
    5174,
    5432,
    6379,
    8000,
    8080,
    8081,
    8888,
    9000,
    27017,
  };

  Future<List<PortConnectionEntry>> captureConnections() async {
    if (!Platform.isWindows) return <PortConnectionEntry>[];

    final snapshot = await _processService.captureGroupedSnapshot();
    final pidToApp = <int, GroupedAppProcess>{};
    for (final app in snapshot.groupedApps) {
      for (final pid in app.pids) {
        pidToApp[pid] = app;
      }
    }

    try {
      final result = await Process.run(
        'netstat',
        const <String>['-ano'],
        runInShell: false,
      );
      if (result.exitCode != 0) return <PortConnectionEntry>[];

      final lines = const LineSplitter().convert(result.stdout.toString());
      final entries = <PortConnectionEntry>[];
      final seenKeys = <String>{};

      for (final rawLine in lines) {
        final line = rawLine.trim();
        if (!line.startsWith('TCP') && !line.startsWith('UDP')) continue;

        final parts = line.split(RegExp(r'\s+'));
        if (parts.length < 4) continue;

        final proto = parts[0];
        final localEndpoint = parts[1];
        final remoteEndpoint = parts[2];

        String state;
        int? pid;
        if (proto == 'TCP' && parts.length >= 5) {
          state = parts[3];
          pid = int.tryParse(parts[4]);
        } else {
          state = 'UDP';
          pid = int.tryParse(parts[3]);
        }

        if (pid == null || pid <= 0) continue;

        final localPort = _extractPort(localEndpoint);
        if (localPort == null) continue;

        final dedupKey = '$proto|$localPort|$remoteEndpoint|$state|$pid';
        if (!seenKeys.add(dedupKey)) continue;

        final app = pidToApp[pid];
        final exeName = app?.executableName ?? 'PID $pid';
        final displayName = app?.displayName ?? 'Process $pid';
        final isProtected = app?.isProtected ??
            ProtectedSystemWhitelist.isProtected(exeName, pid: pid);

        entries.add(
          PortConnectionEntry(
            protocol: proto,
            localAddress: localEndpoint,
            localPort: localPort,
            remoteAddress: remoteEndpoint,
            state: state,
            pid: pid,
            executableName: exeName,
            displayName: displayName,
            isProtected: isProtected,
            isCommonDevPort: _commonDevPorts.contains(localPort),
          ),
        );
      }

      // Sort: Common Dev Listening ports first, then Established, then port asc
      entries.sort((a, b) {
        final devCmp = (b.isCommonDevPort && b.isListening ? 1 : 0)
            .compareTo(a.isCommonDevPort && a.isListening ? 1 : 0);
        if (devCmp != 0) return devCmp;
        final stateCmp =
            (b.isListening ? 2 : (b.isEstablished ? 1 : 0)).compareTo(
          a.isListening ? 2 : (a.isEstablished ? 1 : 0),
        );
        if (stateCmp != 0) return stateCmp;
        return a.localPort.compareTo(b.localPort);
      });

      return entries;
    } catch (_) {
      return <PortConnectionEntry>[];
    }
  }

  Future<void> killPortOwner(PortConnectionEntry entry) async {
    ProtectedSystemWhitelist.assertNotProtected(
      entry.executableName,
      pid: entry.pid,
    );
    if (!Platform.isWindows) return;

    await Process.run(
      'taskkill',
      <String>['/F', '/PID', entry.pid.toString()],
      runInShell: false,
    );
    _processService.terminateSinglePid(entry.pid, entry.executableName);
  }

  int? _extractPort(String endpoint) {
    final lastColon = endpoint.lastIndexOf(':');
    if (lastColon < 0 || lastColon >= endpoint.length - 1) return null;
    return int.tryParse(endpoint.substring(lastColon + 1));
  }
}
