import 'dart:ffi';
import 'dart:io';

import '../l10n/l10n_fill.dart';

import '../../features/disk_cleaner/presentation/l10n/cleaner_strings.dart';
import '../../features/disk_cleaner/presentation/l10n/cleaner_strings_en.dart';
import 'dart:isolate';

import 'package:equatable/equatable.dart';
import 'package:ffi/ffi.dart';
import 'package:path/path.dart' as p;
import 'package:win32/win32.dart';

final class _ShQueryRbInfo extends Struct {
  @Uint32()
  external int cbSize;

  @Int64()
  external int i64Size;

  @Int64()
  external int i64NumItems;
}

typedef _SHQueryRecycleBinWNative = Int32 Function(
  Pointer<Utf16> pszRootPath,
  Pointer<_ShQueryRbInfo> pSHQueryRBInfo,
);
typedef _SHQueryRecycleBinWDart = int Function(
  Pointer<Utf16> pszRootPath,
  Pointer<_ShQueryRbInfo> pSHQueryRBInfo,
);

typedef _SHEmptyRecycleBinNative = Int32 Function(
  IntPtr hwnd,
  Pointer<Utf16> pszRootPath,
  Uint32 dwFlags,
);
typedef _SHEmptyRecycleBinDart = int Function(
  int hwnd,
  Pointer<Utf16> pszRootPath,
  int dwFlags,
);

typedef _RegEnumKeyExWNative = Int32 Function(
  IntPtr hKey,
  Uint32 dwIndex,
  Pointer<Utf16> lpName,
  Pointer<Uint32> lpcchName,
  Pointer<Uint32> lpReserved,
  Pointer<Utf16> lpClass,
  Pointer<Uint32> lpcchClass,
  Pointer<Void> lpftLastWriteTime,
);
typedef _RegEnumKeyExWDart = int Function(
  int hKey,
  int dwIndex,
  Pointer<Utf16> lpName,
  Pointer<Uint32> lpcchName,
  Pointer<Uint32> lpReserved,
  Pointer<Utf16> lpClass,
  Pointer<Uint32> lpcchClass,
  Pointer<Void> lpftLastWriteTime,
);

typedef _RegQueryValueExWNative = Int32 Function(
  IntPtr hKey,
  Pointer<Utf16> lpValueName,
  Pointer<Uint32> lpReserved,
  Pointer<Uint32> lpType,
  Pointer<Uint8> lpData,
  Pointer<Uint32> lpcbData,
);
typedef _RegQueryValueExWDart = int Function(
  int hKey,
  Pointer<Utf16> lpValueName,
  Pointer<Uint32> lpReserved,
  Pointer<Uint32> lpType,
  Pointer<Uint8> lpData,
  Pointer<Uint32> lpcbData,
);

enum CleanupRiskLevel { safe, moderate }

class DriveSpaceStats extends Equatable {
  const DriveSpaceStats({
    required this.totalBytes,
    required this.freeBytes,
    required this.usedBytes,
  });

  final int totalBytes;
  final int freeBytes;
  final int usedBytes;

  double get totalGb => totalBytes / (1024 * 1024 * 1024);
  double get freeGb => freeBytes / (1024 * 1024 * 1024);
  double get usedGb => usedBytes / (1024 * 1024 * 1024);
  double get usedPercent => totalBytes > 0 ? (usedBytes / totalBytes) * 100 : 0;

  @override
  List<Object?> get props => <Object?>[totalBytes, freeBytes, usedBytes];
}

class CleanupTargetItem extends Equatable {
  const CleanupTargetItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.paths,
    required this.sizeBytes,
    required this.fileCount,
    required this.riskLevel,
    required this.isLeftoverFolder,
    this.isSelected = true,
  });

  final String id;
  final String title;
  final String subtitle;
  final List<String> paths;
  final int sizeBytes;
  final int fileCount;
  final CleanupRiskLevel riskLevel;
  final bool isLeftoverFolder;
  final bool isSelected;

  double get sizeMb => sizeBytes / (1024 * 1024);

  CleanupTargetItem copyWith({
    bool? isSelected,
    int? sizeBytes,
    int? fileCount,
  }) {
    return CleanupTargetItem(
      id: id,
      title: title,
      subtitle: subtitle,
      paths: paths,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      fileCount: fileCount ?? this.fileCount,
      riskLevel: riskLevel,
      isLeftoverFolder: isLeftoverFolder,
      isSelected: isSelected ?? this.isSelected,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        id,
        title,
        subtitle,
        paths,
        sizeBytes,
        fileCount,
        riskLevel,
        isLeftoverFolder,
        isSelected,
      ];
}

class DiskCleanupReport extends Equatable {
  const DiskCleanupReport({
    required this.reclaimedBytes,
    required this.deletedFilesCount,
    required this.skippedLockedCount,
  });

  final int reclaimedBytes;
  final int deletedFilesCount;
  final int skippedLockedCount;

  double get reclaimedMb => reclaimedBytes / (1024 * 1024);

  @override
  List<Object?> get props =>
      <Object?>[reclaimedBytes, deletedFilesCount, skippedLockedCount];
}

/// High-speed Revo-style C: Drive Junk, Cache & Orphaned AppData Scanner / Cleaner.
///
/// Performance architecture:
/// - Queries Recycle Bin via native `SHQueryRecycleBinW` (< 1 ms).
/// - Reads installed software directly via 1-level Win32 `RegEnumKeyExW`
///   (< 20 ms, replacing slow recursive `reg query /s` subprocesses).
/// - Uses file-count budgets and developer-folder exclusions so scanning
///   completes in ~1-3 seconds even on heavy dev machines.
class Win32DiskCleanerService {
  Win32DiskCleanerService({
    this.strings = englishCleanerStrings,
  });

  /// The words the junk targets carry; the cleaner's cubit sets the language.
  CleanerStrings strings;

  static const int _sherbNoConfirmation = 0x00000001;
  static const int _sherbNoProgressUi = 0x00000002;
  static const int _sherbNoSound = 0x00000004;

  static const int _maxFilesPerJunkTarget = 12000;
  static const int _maxFilesPerLeftoverDir = 2000;

  static const Set<String> _protectedVendorFolders = <String>{
    'microsoft',
    'windows',
    'packages',
    'programs',
    'temp',
    'connecteddevicesplatform',
    'd3dscache',
    'fontconfig',
    'google',
    'bravesoftware',
    'mozilla',
    'nvidia',
    'nvidia corporation',
    'intel',
    'amd',
    'common files',
    'package cache',
    'windowsapps',
    'syspulse',
    // Common developer & active user-space directories (avoid massive crawls)
    'npm',
    'npm-cache',
    'yarn',
    'pnpm',
    'pub',
    'dart',
    'flutter',
    'android',
    'gradle',
    'nuget',
    'code',
    'vscode',
    'cursor',
    'jetbrains',
    'pip',
    'python',
    'node',
    'github',
    'git',
    'discord',
    'spotify',
    'steam',
    'telegram desktop',
    'whatsapp',
    'zoom',
    'slack',
    'adobe',
    'docker',
    'wsl',
    'ollama',
    'claude',
    'antigravity',
    'opencode',
    'crashdumps',
    'elevateddiagnostics',
    'squirreltemp',
    'cache',
    'caches',
    'identities',
    'peerdistrepub',
    'publishers',
    'virtualstore',
    'cefsharp',
  };

  DriveSpaceStats getCDriveStats() {
    if (!Platform.isWindows) {
      return const DriveSpaceStats(totalBytes: 0, freeBytes: 0, usedBytes: 0);
    }

    final drivePtr = r'C:\'.toNativeUtf16();
    final freeAvailable = calloc<Uint64>();
    final totalBytes = calloc<Uint64>();
    final totalFreeBytes = calloc<Uint64>();

    try {
      if (GetDiskFreeSpaceEx(
            drivePtr,
            freeAvailable,
            totalBytes,
            totalFreeBytes,
          ) ==
          0) {
        return const DriveSpaceStats(totalBytes: 0, freeBytes: 0, usedBytes: 0);
      }

      final total = totalBytes.value;
      final free = freeAvailable.value;
      final used = (total - free).clamp(0, total);
      return DriveSpaceStats(
        totalBytes: total,
        freeBytes: free,
        usedBytes: used,
      );
    } finally {
      calloc.free(drivePtr);
      calloc.free(freeAvailable);
      calloc.free(totalBytes);
      calloc.free(totalFreeBytes);
    }
  }

  /// Scans all system junk categories and orphaned `AppData` / `ProgramData`
  /// directories inside a background Isolate.
  Future<List<CleanupTargetItem>> scanAllTargets() async {
    if (!Platform.isWindows) return <CleanupTargetItem>[];

    final env = Platform.environment;
    final userTemp = env['TEMP'] ?? '';
    final localAppData = env['LOCALAPPDATA'] ?? '';
    final roamingAppData = env['APPDATA'] ?? '';
    const programData = r'C:\ProgramData';

    return Isolate.run(() {
      final installedKeywords = _collectInstalledSoftwareTokensFast();
      final results = <CleanupTargetItem>[];

      // 1. User Temp (%TEMP%)
      if (userTemp.isNotEmpty) {
        final stats = _measureDirectories(
          <String>[userTemp],
          maxFiles: _maxFilesPerJunkTarget,
        );
        results.add(
          CleanupTargetItem(
            id: 'user_temp',
            title: strings.junkUserTemp,
            subtitle: userTemp,
            paths: <String>[userTemp],
            sizeBytes: stats.bytes,
            fileCount: stats.files,
            riskLevel: CleanupRiskLevel.safe,
            isLeftoverFolder: false,
            isSelected: true,
          ),
        );
      }

      // 2. Windows Temp (C:\Windows\Temp)
      const winTemp = r'C:\Windows\Temp';
      final winTempStats = _measureDirectories(
        const <String>[winTemp],
        maxFiles: _maxFilesPerJunkTarget,
      );
      results.add(
        CleanupTargetItem(
          id: 'windows_temp',
          title: strings.junkSystemTemp,
          subtitle: winTemp,
          paths: const <String>[winTemp],
          sizeBytes: winTempStats.bytes,
          fileCount: winTempStats.files,
          riskLevel: CleanupRiskLevel.safe,
          isLeftoverFolder: false,
          isSelected: true,
        ),
      );

      // 3. Windows Prefetch
      const prefetchDir = r'C:\Windows\Prefetch';
      final prefetchStats = _measureDirectories(
        const <String>[prefetchDir],
        maxFiles: _maxFilesPerJunkTarget,
      );
      results.add(
        CleanupTargetItem(
          id: 'windows_prefetch',
          title: strings.junkPrefetch,
          subtitle: prefetchDir,
          paths: const <String>[prefetchDir],
          sizeBytes: prefetchStats.bytes,
          fileCount: prefetchStats.files,
          riskLevel: CleanupRiskLevel.moderate,
          isLeftoverFolder: false,
          isSelected: false,
        ),
      );

      // 4. Browser Caches (Brave, Chrome, Edge)
      final browserCachePaths = <String>[
        if (localAppData.isNotEmpty) ...<String>[
          p.join(localAppData, 'BraveSoftware', 'Brave-Browser', 'User Data',
              'Default', 'Cache'),
          p.join(localAppData, 'BraveSoftware', 'Brave-Browser', 'User Data',
              'Default', 'Code Cache'),
          p.join(localAppData, 'Google', 'Chrome', 'User Data', 'Default',
              'Cache'),
          p.join(localAppData, 'Google', 'Chrome', 'User Data', 'Default',
              'Code Cache'),
          p.join(localAppData, 'Microsoft', 'Edge', 'User Data', 'Default',
              'Cache'),
          p.join(localAppData, 'Microsoft', 'Edge', 'User Data', 'Default',
              'Code Cache'),
        ],
      ];
      final browserStats = _measureDirectories(
        browserCachePaths,
        maxFiles: _maxFilesPerJunkTarget,
      );
      results.add(
        CleanupTargetItem(
          id: 'browser_caches',
          title: strings.junkBrowserCaches,
          subtitle: strings.junkBrowserCachesNote,
          paths: browserCachePaths,
          sizeBytes: browserStats.bytes,
          fileCount: browserStats.files,
          riskLevel: CleanupRiskLevel.safe,
          isLeftoverFolder: false,
          isSelected: true,
        ),
      );

      // 5. Windows Update Download Cache
      const wuCache = r'C:\Windows\SoftwareDistribution\Download';
      final wuStats = _measureDirectories(
        const <String>[wuCache],
        maxFiles: _maxFilesPerJunkTarget,
      );
      results.add(
        CleanupTargetItem(
          id: 'windows_update_cache',
          title: strings.junkUpdateCache,
          subtitle: wuCache,
          paths: const <String>[wuCache],
          sizeBytes: wuStats.bytes,
          fileCount: wuStats.files,
          riskLevel: CleanupRiskLevel.moderate,
          isLeftoverFolder: false,
          isSelected: false,
        ),
      );

      // 6. Recycle Bin (instant native SHQueryRecycleBinW)
      final recycleStats = _queryRecycleBinFast();
      results.add(
        CleanupTargetItem(
          id: 'recycle_bin',
          title: strings.junkRecycleBin,
          subtitle: strings.junkRecycleBinNote,
          paths: const <String>[r'C:\$Recycle.Bin'],
          sizeBytes: recycleStats.bytes,
          fileCount: recycleStats.files,
          riskLevel: CleanupRiskLevel.safe,
          isLeftoverFolder: false,
          isSelected: true,
        ),
      );

      // 7. Revo-Style Orphaned AppData & ProgramData Leftover Scanner
      final scanRoots = <MapEntry<String, String>>[
        if (localAppData.isNotEmpty)
          MapEntry<String, String>('AppData\\Local', localAppData),
        if (roamingAppData.isNotEmpty)
          MapEntry<String, String>('AppData\\Roaming', roamingAppData),
        const MapEntry<String, String>('ProgramData', programData),
      ];

      for (final entry in scanRoots) {
        final rootDir = Directory(entry.value);
        if (!rootDir.existsSync()) continue;
        try {
          for (final entity in rootDir.listSync(followLinks: false)) {
            if (entity is! Directory) continue;
            final folderName = p.basename(entity.path);
            final lower = folderName.toLowerCase();
            if (lower.startsWith('.') ||
                lower.startsWith('{') ||
                _protectedVendorFolders.contains(lower)) {
              continue;
            }

            final isInstalled = installedKeywords.any(
              (kw) => kw.contains(lower) || lower.contains(kw),
            );
            if (isInstalled) continue;

            final stats = _measureDirectories(
              <String>[entity.path],
              maxFiles: _maxFilesPerLeftoverDir,
            );
            if (stats.bytes < 512 * 1024) continue;

            results.add(
              CleanupTargetItem(
                id: 'leftover:${entity.path}',
                title: fillTemplate(strings.leftoverTitle,
                    <String, String>{'folder': folderName, 'root': entry.key}),
                subtitle: entity.path,
                paths: <String>[entity.path],
                sizeBytes: stats.bytes,
                fileCount: stats.files,
                riskLevel: entry.key == 'ProgramData'
                    ? CleanupRiskLevel.moderate
                    : CleanupRiskLevel.safe,
                isLeftoverFolder: true,
                isSelected: false,
              ),
            );
          }
        } catch (_) {}
      }

      return results;
    });
  }

  Future<DiskCleanupReport> cleanSelectedTargets(
    List<CleanupTargetItem> targets,
  ) async {
    final selected = targets.where((t) => t.isSelected).toList();
    if (selected.isEmpty || !Platform.isWindows) {
      return const DiskCleanupReport(
        reclaimedBytes: 0,
        deletedFilesCount: 0,
        skippedLockedCount: 0,
      );
    }

    int recycleReclaimed = 0;
    int recycleDeleted = 0;
    final recycleTarget = selected.where((t) => t.id == 'recycle_bin').toList();
    if (recycleTarget.isNotEmpty) {
      recycleReclaimed = recycleTarget.first.sizeBytes;
      recycleDeleted = recycleTarget.first.fileCount;
      _emptyWindowsRecycleBin();
    }

    final fileTargets = selected.where((t) => t.id != 'recycle_bin').toList();

    final fileReport = await Isolate.run(() {
      int reclaimed = 0;
      int deleted = 0;
      int skipped = 0;

      for (final target in fileTargets) {
        for (final dirPath in target.paths) {
          final dir = Directory(dirPath);
          if (!dir.existsSync()) continue;

          if (target.isLeftoverFolder) {
            final sizeBefore = _measureDirectories(
              <String>[dirPath],
              maxFiles: _maxFilesPerLeftoverDir,
            ).bytes;
            try {
              dir.deleteSync(recursive: true);
              reclaimed += sizeBefore;
              deleted += target.fileCount;
            } catch (_) {
              skipped++;
            }
            continue;
          }

          try {
            for (final entity
                in dir.listSync(recursive: true, followLinks: false)) {
              if (entity is File) {
                try {
                  final len = entity.lengthSync();
                  entity.deleteSync();
                  reclaimed += len;
                  deleted++;
                } catch (_) {
                  skipped++;
                }
              }
            }
          } catch (_) {
            skipped++;
          }
        }
      }

      return DiskCleanupReport(
        reclaimedBytes: reclaimed,
        deletedFilesCount: deleted,
        skippedLockedCount: skipped,
      );
    });

    return DiskCleanupReport(
      reclaimedBytes: fileReport.reclaimedBytes + recycleReclaimed,
      deletedFilesCount: fileReport.deletedFilesCount + recycleDeleted,
      skippedLockedCount: fileReport.skippedLockedCount,
    );
  }

  static _DirMeasure _queryRecycleBinFast() {
    try {
      final shell32 = DynamicLibrary.open('shell32.dll');
      final fn = shell32.lookupFunction<_SHQueryRecycleBinWNative,
          _SHQueryRecycleBinWDart>('SHQueryRecycleBinW');
      final rootPtr = r'C:\'.toNativeUtf16();
      final info = calloc<_ShQueryRbInfo>();
      info.ref.cbSize = sizeOf<_ShQueryRbInfo>();
      try {
        final hr = fn(rootPtr, info);
        if (hr == 0) {
          return _DirMeasure(
            bytes: info.ref.i64Size.clamp(0, 1 << 60),
            files: info.ref.i64NumItems.clamp(0, 1 << 30),
          );
        }
      } finally {
        calloc.free(rootPtr);
        calloc.free(info);
      }
    } catch (_) {}
    return const _DirMeasure(bytes: 0, files: 0);
  }

  void _emptyWindowsRecycleBin() {
    try {
      final shell32 = DynamicLibrary.open('shell32.dll');
      final fn = shell32.lookupFunction<_SHEmptyRecycleBinNative,
          _SHEmptyRecycleBinDart>('SHEmptyRecycleBinW');
      final rootPtr = r'C:\'.toNativeUtf16();
      try {
        fn(
          NULL,
          rootPtr,
          _sherbNoConfirmation | _sherbNoProgressUi | _sherbNoSound,
        );
      } finally {
        calloc.free(rootPtr);
      }
    } catch (_) {}
  }

  /// Reads 1st-level Uninstall subkeys directly via Win32 `RegEnumKeyExW`
  /// (< 20 ms total) instead of slow recursive `reg query /s`.
  static Set<String> _collectInstalledSoftwareTokensFast() {
    final tokens = <String>{};

    final advapi32 = DynamicLibrary.open('advapi32.dll');
    final regEnumKeyEx =
        advapi32.lookupFunction<_RegEnumKeyExWNative, _RegEnumKeyExWDart>(
            'RegEnumKeyExW');
    final regQueryValueEx =
        advapi32.lookupFunction<_RegQueryValueExWNative, _RegQueryValueExWDart>(
            'RegQueryValueExW');

    final uninstallPaths = <MapEntry<int, String>>[
      const MapEntry<int, String>(
        HKEY_LOCAL_MACHINE,
        r'SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall',
      ),
      const MapEntry<int, String>(
        HKEY_LOCAL_MACHINE,
        r'SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall',
      ),
      const MapEntry<int, String>(
        HKEY_CURRENT_USER,
        r'SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall',
      ),
    ];

    final subKeyNameBuf = wsalloc(256);
    final subKeyNameLen = calloc<Uint32>();
    final displayNameValPtr = 'DisplayName'.toNativeUtf16();
    final valueTypePtr = calloc<Uint32>();
    final valueDataBuf = calloc<Uint8>(512);
    final valueDataLen = calloc<Uint32>();
    final hRootPtr = calloc<HKEY>();
    final hSubPtr = calloc<HKEY>();

    try {
      for (final entry in uninstallPaths) {
        final pathPtr = entry.value.toNativeUtf16();
        try {
          if (RegOpenKeyEx(entry.key, pathPtr, 0, KEY_READ, hRootPtr) !=
              ERROR_SUCCESS) {
            continue;
          }
          final hRoot = hRootPtr.value;
          try {
            int index = 0;
            while (true) {
              subKeyNameLen.value = 256;
              final enumRes = regEnumKeyEx(
                hRoot,
                index,
                subKeyNameBuf,
                subKeyNameLen,
                nullptr,
                nullptr,
                nullptr,
                nullptr,
              );
              if (enumRes == ERROR_NO_MORE_ITEMS) break;
              index++;
              if (enumRes != ERROR_SUCCESS) continue;

              final subName = subKeyNameBuf.toDartString();
              if (subName.length >= 3 && !subName.startsWith('{')) {
                tokens.add(subName.toLowerCase());
              }

              if (RegOpenKeyEx(hRoot, subKeyNameBuf, 0, KEY_READ, hSubPtr) ==
                  ERROR_SUCCESS) {
                try {
                  valueDataLen.value = 512;
                  if (regQueryValueEx(
                        hSubPtr.value,
                        displayNameValPtr,
                        nullptr,
                        valueTypePtr,
                        valueDataBuf,
                        valueDataLen,
                      ) ==
                      ERROR_SUCCESS) {
                    final name =
                        valueDataBuf.cast<Utf16>().toDartString().toLowerCase();
                    if (name.length >= 3) {
                      tokens.add(name);
                      for (final word in name.split(RegExp(r'[\s\-_]+'))) {
                        if (word.length >= 4) tokens.add(word);
                      }
                    }
                  }
                } finally {
                  RegCloseKey(hSubPtr.value);
                }
              }
            }
          } finally {
            RegCloseKey(hRoot);
          }
        } finally {
          calloc.free(pathPtr);
        }
      }
    } finally {
      free(subKeyNameBuf);
      calloc.free(subKeyNameLen);
      calloc.free(displayNameValPtr);
      calloc.free(valueTypePtr);
      calloc.free(valueDataBuf);
      calloc.free(valueDataLen);
      calloc.free(hRootPtr);
      calloc.free(hSubPtr);
    }

    for (final pf in const <String>[
      r'C:\Program Files',
      r'C:\Program Files (x86)',
    ]) {
      final dir = Directory(pf);
      if (!dir.existsSync()) continue;
      try {
        for (final entity in dir.listSync(followLinks: false)) {
          if (entity is Directory) {
            final base = p.basename(entity.path).toLowerCase();
            if (base.length >= 3) tokens.add(base);
          }
        }
      } catch (_) {}
    }

    return tokens;
  }

  /// Iterative stack-based directory measurement with a hard file-count cap
  /// so massive nested trees never freeze the scan.
  static _DirMeasure _measureDirectories(
    List<String> paths, {
    required int maxFiles,
  }) {
    int totalBytes = 0;
    int totalFiles = 0;

    for (final dirPath in paths) {
      if (totalFiles >= maxFiles) break;
      final root = Directory(dirPath);
      if (!root.existsSync()) continue;

      final stack = <Directory>[root];
      while (stack.isNotEmpty && totalFiles < maxFiles) {
        final current = stack.removeLast();
        try {
          for (final entity in current.listSync(followLinks: false)) {
            if (totalFiles >= maxFiles) break;
            if (entity is Link) continue;
            if (entity is File) {
              try {
                totalBytes += entity.lengthSync();
                totalFiles++;
              } catch (_) {}
            } else if (entity is Directory) {
              stack.add(entity);
            }
          }
        } catch (_) {}
      }
    }

    return _DirMeasure(bytes: totalBytes, files: totalFiles);
  }
}

class _DirMeasure {
  const _DirMeasure({required this.bytes, required this.files});
  final int bytes;
  final int files;
}
