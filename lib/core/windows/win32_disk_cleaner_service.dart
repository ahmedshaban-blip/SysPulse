import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

import 'package:equatable/equatable.dart';
import 'package:ffi/ffi.dart';
import 'package:path/path.dart' as p;
import 'package:win32/win32.dart';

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

/// Revo-style C: Drive Junk, Cache & Orphaned AppData Scanner / Cleaner.
class Win32DiskCleanerService {
  static const int _sherbNoConfirmation = 0x00000001;
  static const int _sherbNoProgressUi = 0x00000002;
  static const int _sherbNoSound = 0x00000004;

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

    final installedKeywords = await _collectInstalledSoftwareTokens();

    return Isolate.run(() {
      final results = <CleanupTargetItem>[];

      // 1. User Temp (%TEMP%)
      if (userTemp.isNotEmpty) {
        final stats = _measureDirectories(<String>[userTemp]);
        results.add(
          CleanupTargetItem(
            id: 'user_temp',
            title: 'User Temporary Files (%TEMP%)',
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
      final winTempStats = _measureDirectories(<String>[winTemp]);
      results.add(
        CleanupTargetItem(
          id: 'windows_temp',
          title: 'Windows System Temp',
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
      final prefetchStats = _measureDirectories(<String>[prefetchDir]);
      results.add(
        CleanupTargetItem(
          id: 'windows_prefetch',
          title: 'Windows Prefetch Cache',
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
      final browserStats = _measureDirectories(browserCachePaths);
      results.add(
        CleanupTargetItem(
          id: 'browser_caches',
          title: 'Browser Caches (Brave, Chrome, Edge)',
          subtitle: 'HTTP & V8 bytecode caches (preserves logins & bookmarks)',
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
      final wuStats = _measureDirectories(<String>[wuCache]);
      results.add(
        CleanupTargetItem(
          id: 'windows_update_cache',
          title: 'Windows Update Download Cache',
          subtitle: wuCache,
          paths: const <String>[wuCache],
          sizeBytes: wuStats.bytes,
          fileCount: wuStats.files,
          riskLevel: CleanupRiskLevel.moderate,
          isLeftoverFolder: false,
          isSelected: false,
        ),
      );

      // 6. Recycle Bin
      const recyclePath = r'C:\$Recycle.Bin';
      final recycleStats = _measureDirectories(<String>[recyclePath]);
      results.add(
        CleanupTargetItem(
          id: 'recycle_bin',
          title: 'Windows Recycle Bin',
          subtitle: 'Empties deleted files across C: drive',
          paths: const <String>[recyclePath],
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
                _protectedVendorFolders.contains(lower)) {
              continue;
            }

            final isInstalled = installedKeywords.any(
              (kw) => kw.contains(lower) || lower.contains(kw),
            );
            if (isInstalled) continue;

            final stats = _measureDirectories(<String>[entity.path]);
            if (stats.bytes < 512 * 1024) continue; // Ignore tiny < 512 KB

            results.add(
              CleanupTargetItem(
                id: 'leftover:${entity.path}',
                title: '$folderName (${entry.key} Leftover)',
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
        } catch (_) {
          // Skip protected folders
        }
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

    final emptyRecycleBin = selected.any((t) => t.id == 'recycle_bin');
    if (emptyRecycleBin) {
      _emptyWindowsRecycleBin();
    }

    final fileTargets =
        selected.where((t) => t.id != 'recycle_bin').toList();

    return Isolate.run(() {
      int reclaimed = 0;
      int deleted = 0;
      int skipped = 0;

      for (final target in fileTargets) {
        for (final dirPath in target.paths) {
          final dir = Directory(dirPath);
          if (!dir.existsSync()) continue;

          if (target.isLeftoverFolder) {
            final sizeBefore = _measureDirectories(<String>[dirPath]).bytes;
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
    } catch (_) {
      // Ignore if Recycle Bin is already empty
    }
  }

  Future<Set<String>> _collectInstalledSoftwareTokens() async {
    final tokens = <String>{};
    final uninstallKeys = <String>[
      r'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall',
      r'HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall',
      r'HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall',
    ];

    for (final key in uninstallKeys) {
      try {
        final res = await Process.run(
          'reg',
          <String>['query', key, '/s', '/v', 'DisplayName'],
          runInShell: false,
        );
        if (res.exitCode == 0) {
          final lines = res.stdout.toString().split('\n');
          for (final line in lines) {
            if (!line.contains('DisplayName')) continue;
            final parts = line.split('REG_SZ');
            if (parts.length < 2) continue;
            final name = parts[1].trim().toLowerCase();
            if (name.length >= 3) {
              tokens.add(name);
              for (final word in name.split(RegExp(r'[\s\-_]+'))) {
                if (word.length >= 4) tokens.add(word);
              }
            }
          }
        }
      } catch (_) {}
    }

    // Also include installed directories inside Program Files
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

  static _DirMeasure _measureDirectories(List<String> paths) {
    int totalBytes = 0;
    int totalFiles = 0;

    for (final dirPath in paths) {
      final dir = Directory(dirPath);
      if (!dir.existsSync()) continue;
      try {
        for (final entity
            in dir.listSync(recursive: true, followLinks: false)) {
          if (entity is File) {
            try {
              totalBytes += entity.lengthSync();
              totalFiles++;
            } catch (_) {
              // Skip locked files
            }
          }
        }
      } catch (_) {
        // Skip access-denied subtrees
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
