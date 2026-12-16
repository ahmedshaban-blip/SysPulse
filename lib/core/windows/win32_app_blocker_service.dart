import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:ffi/ffi.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:win32/win32.dart';

import 'protected_system_whitelist.dart';
import 'win32_privilege_service.dart';
import 'win32_process_service.dart';

class BlockedAppRule extends Equatable {
  const BlockedAppRule({
    required this.executableName,
    required this.ifeoLocked,
    required this.blockedCount,
    required this.addedAt,
  });

  final String executableName;
  final bool ifeoLocked;
  final int blockedCount;
  final DateTime addedAt;

  BlockedAppRule copyWith({
    String? executableName,
    bool? ifeoLocked,
    int? blockedCount,
    DateTime? addedAt,
  }) {
    return BlockedAppRule(
      executableName: executableName ?? this.executableName,
      ifeoLocked: ifeoLocked ?? this.ifeoLocked,
      blockedCount: blockedCount ?? this.blockedCount,
      addedAt: addedAt ?? this.addedAt,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'executableName': executableName,
        'ifeoLocked': ifeoLocked,
        'blockedCount': blockedCount,
        'addedAt': addedAt.toIso8601String(),
      };

  factory BlockedAppRule.fromJson(Map<String, dynamic> json) {
    return BlockedAppRule(
      executableName: json['executableName'] as String,
      ifeoLocked: json['ifeoLocked'] as bool? ?? false,
      blockedCount: json['blockedCount'] as int? ?? 0,
      addedAt: DateTime.tryParse(json['addedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  @override
  List<Object?> get props =>
      <Object?>[executableName, ifeoLocked, blockedCount, addedAt];
}

class BlockedAttemptLog extends Equatable {
  const BlockedAttemptLog({
    required this.executableName,
    required this.mechanism,
    required this.timestamp,
  });

  final String executableName;
  final String mechanism;
  final DateTime timestamp;

  @override
  List<Object?> get props => <Object?>[executableName, mechanism, timestamp];
}

class StartupGuardItem extends Equatable {
  const StartupGuardItem({
    required this.id,
    required this.name,
    required this.commandOrPath,
    required this.sourceType, // 'HKCU Run' | 'HKLM Run' | 'Scheduled Task'
    required this.isEnabled,
  });

  final String id;
  final String name;
  final String commandOrPath;
  final String sourceType;
  final bool isEnabled;

  @override
  List<Object?> get props =>
      <Object?>[id, name, commandOrPath, sourceType, isEnabled];
}

/// App Blocker & Freeze Mode Engine:
/// 1. Primary Watchdog Engine: polls active processes every 1.5s and terminates
///    blacklisted `.exe` instances immediately upon spawn, logging every block.
/// 2. Secondary IFEO Registry Lock (Admin Optional): sets
///    `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\<app>.exe`
///    `Debugger = systray.exe` so Windows prevents the binary from launching.
/// 3. Startup & Scheduled Task Guard: enumerates and toggles `HKCU/HKLM Run`
///    entries and background update `Scheduled Tasks`.
class Win32AppBlockerService {
  Win32AppBlockerService({
    required SharedPreferences prefs,
    required Win32ProcessService processService,
    required Win32PrivilegeService privilegeService,
  })  : _prefs = prefs,
        _processService = processService,
        _privilegeService = privilegeService;

  static const String _rulesKey = 'syspulse_blocked_rules_v1';
  static const String _watchdogEnabledKey = 'syspulse_watchdog_enabled_v1';
  static const String _ifeoBasePath =
      r'SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options';
  static const String _runKeyPath =
      r'SOFTWARE\Microsoft\Windows\CurrentVersion\Run';
  static const String _disabledRunKeyPath =
      r'SOFTWARE\Microsoft\Windows\CurrentVersion\Run-SysPulseDisabled';

  final SharedPreferences _prefs;
  final Win32ProcessService _processService;
  final Win32PrivilegeService _privilegeService;

  Timer? _watchdogTimer;
  final List<BlockedAttemptLog> _logs = <BlockedAttemptLog>[];
  void Function()? _onWatchdogEvent;

  List<BlockedAttemptLog> get logs => List<BlockedAttemptLog>.unmodifiable(_logs);

  bool get isWatchdogEnabled =>
      _prefs.getBool(_watchdogEnabledKey) ?? true;

  List<BlockedAppRule> loadRules() {
    final raw = _prefs.getString(_rulesKey);
    if (raw == null || raw.isEmpty) return <BlockedAppRule>[];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => BlockedAppRule.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> _saveRules(List<BlockedAppRule> rules) async {
    final encoded = jsonEncode(rules.map((r) => r.toJson()).toList());
    await _prefs.setString(_rulesKey, encoded);
  }

  void startWatchdog({void Function()? onBlocked}) {
    _onWatchdogEvent = onBlocked;
    _watchdogTimer?.cancel();
    if (!isWatchdogEnabled) return;

    _watchdogTimer = Timer.periodic(
      const Duration(milliseconds: 1500),
      (_) => _runWatchdogSweep(),
    );
  }

  Future<void> setWatchdogEnabled(bool enabled) async {
    await _prefs.setBool(_watchdogEnabledKey, enabled);
    if (enabled) {
      startWatchdog(onBlocked: _onWatchdogEvent);
    } else {
      _watchdogTimer?.cancel();
    }
  }

  Future<void> _runWatchdogSweep() async {
    if (!Platform.isWindows) return;
    final rules = loadRules();
    if (rules.isEmpty) return;

    final ruleMap = <String, BlockedAppRule>{
      for (final r in rules) r.executableName.toLowerCase(): r,
    };

    final snapshot = await _processService.captureGroupedSnapshot();
    bool updated = false;

    for (final app in snapshot.groupedApps) {
      final key = app.executableName.toLowerCase();
      final matched = ruleMap[key];
      if (matched == null || app.isProtected) continue;

      try {
        await _processService.killProcessTree(
          executableName: app.executableName,
          pids: app.pids,
        );
        ruleMap[key] = matched.copyWith(
          blockedCount: matched.blockedCount + 1,
        );
        _logs.insert(
          0,
          BlockedAttemptLog(
            executableName: app.executableName,
            mechanism: 'Watchdog Terminate (${app.instanceCount} procs)',
            timestamp: DateTime.now(),
          ),
        );
        if (_logs.length > 100) {
          _logs.removeLast();
        }
        updated = true;
      } catch (_) {
        // Skip if process already exited or requires elevation
      }
    }

    if (updated) {
      await _saveRules(ruleMap.values.toList());
      _onWatchdogEvent?.call();
    }
  }

  Future<void> addBlockedApp(
    String rawExecutableName, {
    bool enableIfeo = false,
  }) async {
    var normalized = ProtectedSystemWhitelist.normalize(rawExecutableName);
    if (!normalized.endsWith('.exe')) {
      normalized = '$normalized.exe';
    }
    ProtectedSystemWhitelist.assertNotProtected(normalized);

    final rules = loadRules();
    final existingIdx = rules.indexWhere(
      (r) => r.executableName.toLowerCase() == normalized,
    );

    bool ifeoApplied = false;
    if (enableIfeo) {
      ifeoApplied = setIfeoLock(normalized, lock: true);
    }

    if (existingIdx >= 0) {
      rules[existingIdx] = rules[existingIdx].copyWith(
        ifeoLocked: ifeoApplied,
      );
    } else {
      rules.add(
        BlockedAppRule(
          executableName: normalized,
          ifeoLocked: ifeoApplied,
          blockedCount: 0,
          addedAt: DateTime.now(),
        ),
      );
    }

    await _saveRules(rules);
    await _runWatchdogSweep();
  }

  Future<void> removeBlockedApp(String executableName) async {
    final normalized = ProtectedSystemWhitelist.normalize(executableName);
    final rules = loadRules();
    final idx = rules.indexWhere(
      (r) => r.executableName.toLowerCase() == normalized,
    );
    if (idx >= 0) {
      if (rules[idx].ifeoLocked) {
        setIfeoLock(normalized, lock: false);
      }
      rules.removeAt(idx);
      await _saveRules(rules);
    }
  }

  Future<bool> toggleIfeoForApp(String executableName, bool lock) async {
    final normalized = ProtectedSystemWhitelist.normalize(executableName);
    ProtectedSystemWhitelist.assertNotProtected(normalized);

    final success = setIfeoLock(normalized, lock: lock);
    if (!success) return false;

    final rules = loadRules();
    final idx = rules.indexWhere(
      (r) => r.executableName.toLowerCase() == normalized,
    );
    if (idx >= 0) {
      rules[idx] = rules[idx].copyWith(ifeoLocked: lock);
      await _saveRules(rules);
    }
    return true;
  }

  /// Writes or removes `Debugger = systray.exe` under HKLM IFEO.
  /// Requires Administrator privileges.
  bool setIfeoLock(String executableName, {required bool lock}) {
    if (!Platform.isWindows) return false;
    final normalized = ProtectedSystemWhitelist.normalize(executableName);
    ProtectedSystemWhitelist.assertNotProtected(normalized);

    if (!_privilegeService.isElevated()) {
      return false;
    }

    final subKeyPath = '$_ifeoBasePath\\$normalized';
    final subKeyPtr = subKeyPath.toNativeUtf16();

    try {
      if (!lock) {
        final deleteRes = RegDeleteKey(HKEY_LOCAL_MACHINE, subKeyPtr);
        return deleteRes == ERROR_SUCCESS || deleteRes == ERROR_FILE_NOT_FOUND;
      }

      final hKeyPtr = calloc<HKEY>();
      final dispositionPtr = calloc<DWORD>();
      final valueNamePtr = 'Debugger'.toNativeUtf16();
      // systray.exe exits immediately with 0 side effects on modern Windows
      final debuggerTargetPtr = 'systray.exe'.toNativeUtf16();

      try {
        final createRes = RegCreateKeyEx(
          HKEY_LOCAL_MACHINE,
          subKeyPtr,
          0,
          nullptr,
          REG_OPTION_NON_VOLATILE,
          KEY_WRITE,
          nullptr,
          hKeyPtr,
          dispositionPtr,
        );
        if (createRes != ERROR_SUCCESS) return false;

        try {
          const byteLen = ('systray.exe'.length + 1) * 2;
          final setRes = RegSetValueEx(
            hKeyPtr.value,
            valueNamePtr,
            0,
            REG_SZ,
            debuggerTargetPtr.cast<Uint8>(),
            byteLen,
          );
          if (setRes == ERROR_SUCCESS) {
            _logs.insert(
              0,
              BlockedAttemptLog(
                executableName: normalized,
                mechanism: 'IFEO Kernel Registry Lock Armed',
                timestamp: DateTime.now(),
              ),
            );
            return true;
          }
          return false;
        } finally {
          RegCloseKey(hKeyPtr.value);
        }
      } finally {
        calloc.free(hKeyPtr);
        calloc.free(dispositionPtr);
        calloc.free(valueNamePtr);
        calloc.free(debuggerTargetPtr);
      }
    } finally {
      calloc.free(subKeyPtr);
    }
  }

  /// Enumerates `HKCU\...\Run`, `HKLM\...\Run`, and non-system Scheduled Tasks.
  Future<List<StartupGuardItem>> listStartupAndTasks() async {
    if (!Platform.isWindows) return <StartupGuardItem>[];

    final items = <StartupGuardItem>[
      ..._readRunRegistry(HKEY_CURRENT_USER, _runKeyPath, 'HKCU Run', true),
      ..._readRunRegistry(
          HKEY_CURRENT_USER, _disabledRunKeyPath, 'HKCU Run', false),
      ..._readRunRegistry(HKEY_LOCAL_MACHINE, _runKeyPath, 'HKLM Run', true),
      ..._readRunRegistry(
          HKEY_LOCAL_MACHINE, _disabledRunKeyPath, 'HKLM Run', false),
    ];

    try {
      final result = await Process.run(
        'schtasks',
        <String>['/Query', '/FO', 'CSV', '/NH'],
        runInShell: false,
      );
      if (result.exitCode == 0) {
        final lines = const LineSplitter().convert(result.stdout.toString());
        for (final line in lines) {
          final cols = _parseCsvLine(line);
          if (cols.length < 3) continue;
          final taskName = cols[0];
          final status = cols[2];
          if (taskName.startsWith(r'\Microsoft\Windows\')) continue;
          items.add(
            StartupGuardItem(
              id: 'task:$taskName',
              name: taskName.split(r'\').last,
              commandOrPath: taskName,
              sourceType: 'Scheduled Task',
              isEnabled: status.toLowerCase() != 'disabled',
            ),
          );
        }
      }
    } catch (_) {
      // Ignore if schtasks is restricted
    }

    return items;
  }

  Future<bool> toggleStartupOrTask(
    StartupGuardItem item,
    bool enable,
  ) async {
    if (!Platform.isWindows) return false;

    if (item.sourceType == 'Scheduled Task') {
      final result = await Process.run(
        'schtasks',
        <String>[
          '/Change',
          '/TN',
          item.commandOrPath,
          enable ? '/Enable' : '/Disable',
        ],
        runInShell: false,
      );
      return result.exitCode == 0;
    }

    final root = item.sourceType == 'HKLM Run'
        ? HKEY_LOCAL_MACHINE
        : HKEY_CURRENT_USER;
    final fromPath = enable ? _disabledRunKeyPath : _runKeyPath;
    final toPath = enable ? _runKeyPath : _disabledRunKeyPath;

    return _moveRegistryValue(
      root: root,
      fromSubKey: fromPath,
      toSubKey: toPath,
      valueName: item.name,
      valueData: item.commandOrPath,
    );
  }

  List<StartupGuardItem> _readRunRegistry(
    int root,
    String subKey,
    String sourceLabel,
    bool isEnabled,
  ) {
    final results = <StartupGuardItem>[];
    final subKeyPtr = subKey.toNativeUtf16();
    final hKeyPtr = calloc<HKEY>();

    try {
      if (RegOpenKeyEx(root, subKeyPtr, 0, KEY_READ, hKeyPtr) !=
          ERROR_SUCCESS) {
        return results;
      }

      final hKey = hKeyPtr.value;
      final nameBuf = wsalloc(512);
      final nameLen = calloc<DWORD>();
      final dataBuf = calloc<Uint8>(2048);
      final dataLen = calloc<DWORD>();
      final typePtr = calloc<DWORD>();

      try {
        int index = 0;
        while (true) {
          nameLen.value = 512;
          dataLen.value = 2048;
          final enumRes = RegEnumValue(
            hKey,
            index,
            nameBuf,
            nameLen,
            nullptr,
            typePtr,
            dataBuf,
            dataLen,
          );
          if (enumRes == ERROR_NO_MORE_ITEMS) break;
          if (enumRes == ERROR_SUCCESS &&
              (typePtr.value == REG_SZ || typePtr.value == REG_EXPAND_SZ)) {
            final name = nameBuf.toDartString();
            final cmd = dataBuf.cast<Utf16>().toDartString();
            results.add(
              StartupGuardItem(
                id: '$sourceLabel:$name',
                name: name,
                commandOrPath: cmd,
                sourceType: sourceLabel,
                isEnabled: isEnabled,
              ),
            );
          }
          index++;
        }
      } finally {
        RegCloseKey(hKey);
        free(nameBuf);
        calloc.free(nameLen);
        calloc.free(dataBuf);
        calloc.free(dataLen);
        calloc.free(typePtr);
      }
    } finally {
      calloc.free(subKeyPtr);
      calloc.free(hKeyPtr);
    }
    return results;
  }

  bool _moveRegistryValue({
    required int root,
    required String fromSubKey,
    required String toSubKey,
    required String valueName,
    required String valueData,
  }) {
    final toPtr = toSubKey.toNativeUtf16();
    final fromPtr = fromSubKey.toNativeUtf16();
    final valNamePtr = valueName.toNativeUtf16();
    final valDataPtr = valueData.toNativeUtf16();
    final hToPtr = calloc<HKEY>();
    final hFromPtr = calloc<HKEY>();
    final dispPtr = calloc<DWORD>();

    try {
      if (RegCreateKeyEx(
            root,
            toPtr,
            0,
            nullptr,
            REG_OPTION_NON_VOLATILE,
            KEY_WRITE,
            nullptr,
            hToPtr,
            dispPtr,
          ) !=
          ERROR_SUCCESS) {
        return false;
      }

      try {
        final byteLen = (valueData.length + 1) * 2;
        if (RegSetValueEx(
              hToPtr.value,
              valNamePtr,
              0,
              REG_SZ,
              valDataPtr.cast<Uint8>(),
              byteLen,
            ) !=
            ERROR_SUCCESS) {
          return false;
        }
      } finally {
        RegCloseKey(hToPtr.value);
      }

      if (RegOpenKeyEx(root, fromPtr, 0, KEY_WRITE, hFromPtr) ==
          ERROR_SUCCESS) {
        try {
          RegDeleteValue(hFromPtr.value, valNamePtr);
        } finally {
          RegCloseKey(hFromPtr.value);
        }
      }
      return true;
    } finally {
      calloc.free(toPtr);
      calloc.free(fromPtr);
      calloc.free(valNamePtr);
      calloc.free(valDataPtr);
      calloc.free(hToPtr);
      calloc.free(hFromPtr);
      calloc.free(dispPtr);
    }
  }

  List<String> _parseCsvLine(String line) {
    final results = <String>[];
    final buffer = StringBuffer();
    bool inQuotes = false;
    for (int i = 0; i < line.length; i++) {
      final ch = line[i];
      if (ch == '"') {
        inQuotes = !inQuotes;
      } else if (ch == ',' && !inQuotes) {
        results.add(buffer.toString());
        buffer.clear();
      } else {
        buffer.write(ch);
      }
    }
    results.add(buffer.toString());
    return results;
  }

  void dispose() {
    _watchdogTimer?.cancel();
  }
}
