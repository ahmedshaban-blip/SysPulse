import 'dart:io';
import 'dart:isolate';

import 'package:equatable/equatable.dart';
import 'package:path/path.dart' as p;

class LargeStorageItem extends Equatable {
  const LargeStorageItem({
    required this.name,
    required this.fullPath,
    required this.sizeBytes,
    required this.isDirectory,
    required this.category,
  });

  final String name;
  final String fullPath;
  final int sizeBytes;
  final bool isDirectory;
  final String category;

  double get sizeMb => sizeBytes / (1024 * 1024);
  double get sizeGb => sizeBytes / (1024 * 1024 * 1024);

  String get formattedSize {
    if (sizeGb >= 1.0) return '${sizeGb.toStringAsFixed(2)} GB';
    return '${sizeMb.toStringAsFixed(1)} MB';
  }

  @override
  List<Object?> get props =>
      <Object?>[name, fullPath, sizeBytes, isDirectory, category];
}

class LargeHuntReport extends Equatable {
  const LargeHuntReport({
    required this.largestFiles,
    required this.largestFolders,
    required this.scannedFilesCount,
  });

  final List<LargeStorageItem> largestFiles;
  final List<LargeStorageItem> largestFolders;
  final int scannedFilesCount;

  @override
  List<Object?> get props =>
      <Object?>[largestFiles, largestFolders, scannedFilesCount];
}

/// Scans high-value user, developer, and cache paths on `C:` inside a background
/// Isolate to surface the Top N largest files and heaviest reclaimable folders
/// (e.g. Crash Dumps, ISOs, Installers, Gradle/Pub/Android caches) while
/// strictly protecting Windows OS system directories.
class Win32LargeFileHunterService {
  static const int _maxTotalFilesScanned = 95000;
  static const int _maxFilesPerFolderMeasure = 15000;

  static const Set<String> _forbiddenDeletePrefixes = <String>{
    r'c:\windows',
    r'c:\program files',
    r'c:\program files (x86)',
    r'c:\$recycle.bin',
    r'c:\system volume information',
  };

  Future<LargeHuntReport> huntLargeItems({
    required int minSizeMb,
    required int maxResults,
  }) async {
    if (!Platform.isWindows) {
      return const LargeHuntReport(
        largestFiles: <LargeStorageItem>[],
        largestFolders: <LargeStorageItem>[],
        scannedFilesCount: 0,
      );
    }

    final env = Platform.environment;
    final userProfile = env['USERPROFILE'] ?? '';
    final localAppData = env['LOCALAPPDATA'] ?? '';
    final roamingAppData = env['APPDATA'] ?? '';
    final tempDir = env['TEMP'] ?? '';

    final fileScanRoots = <String>[
      if (userProfile.isNotEmpty) ...<String>[
        p.join(userProfile, 'Downloads'),
        p.join(userProfile, 'Desktop'),
        p.join(userProfile, 'Videos'),
        p.join(userProfile, 'Documents'),
        p.join(userProfile, '.gradle'),
        p.join(userProfile, '.android'),
      ],
      if (localAppData.isNotEmpty) ...<String>[
        p.join(localAppData, 'CrashDumps'),
        p.join(localAppData, 'Temp'),
        p.join(localAppData, 'Pub'),
        p.join(localAppData, 'Android'),
        p.join(localAppData, 'npm-cache'),
      ],
      if (tempDir.isNotEmpty) tempDir,
      r'C:\Windows\Minidump',
    ];

    final candidateFolderRoots = <MapEntry<String, String>>[
      if (userProfile.isNotEmpty) ...<MapEntry<String, String>>[
        MapEntry<String, String>(
            'Gradle Cache', p.join(userProfile, '.gradle', 'caches')),
        MapEntry<String, String>('Downloads', p.join(userProfile, 'Downloads')),
        MapEntry<String, String>(
            'Android AVDs', p.join(userProfile, '.android', 'avd')),
      ],
      if (localAppData.isNotEmpty) ...<MapEntry<String, String>>[
        MapEntry<String, String>(
            'Crash Dumps', p.join(localAppData, 'CrashDumps')),
        MapEntry<String, String>(
            'Dart Pub Cache', p.join(localAppData, 'Pub', 'Cache')),
        MapEntry<String, String>(
            'npm Cache', p.join(localAppData, 'npm-cache')),
        MapEntry<String, String>(
            'pip Cache', p.join(localAppData, 'pip', 'Cache')),
        MapEntry<String, String>('NuGet Cache', p.join(localAppData, 'NuGet')),
        MapEntry<String, String>('User Temp', p.join(localAppData, 'Temp')),
      ],
      if (roamingAppData.isNotEmpty)
        MapEntry<String, String>('Roaming Cache', roamingAppData),
    ];

    final minBytes = minSizeMb * 1024 * 1024;

    return Isolate.run(() {
      final foundFiles = <LargeStorageItem>[];
      final seenPaths = <String>{};
      int scanned = 0;

      // 1. Scan for large individual files
      for (final rootPath in fileScanRoots) {
        if (scanned >= _maxTotalFilesScanned) break;
        final root = Directory(rootPath);
        if (!root.existsSync()) continue;

        final stack = <Directory>[root];
        while (stack.isNotEmpty && scanned < _maxTotalFilesScanned) {
          final current = stack.removeLast();
          try {
            for (final entity in current.listSync(followLinks: false)) {
              if (scanned >= _maxTotalFilesScanned) break;
              if (entity is Link) continue;
              if (entity is File) {
                scanned++;
                try {
                  final size = entity.lengthSync();
                  if (size >= minBytes) {
                    final lower = entity.path.toLowerCase();
                    if (seenPaths.add(lower)) {
                      foundFiles.add(
                        LargeStorageItem(
                          name: p.basename(entity.path),
                          fullPath: entity.path,
                          sizeBytes: size,
                          isDirectory: false,
                          category: _classifyFile(entity.path),
                        ),
                      );
                    }
                  }
                } catch (_) {}
              } else if (entity is Directory) {
                stack.add(entity);
              }
            }
          } catch (_) {}
        }
      }

      foundFiles.sort((a, b) => b.sizeBytes.compareTo(a.sizeBytes));

      // 2. Measure heavy reclaimable folders
      final foundFolders = <LargeStorageItem>[];
      final seenFolders = <String>{};

      for (final entry in candidateFolderRoots) {
        final dir = Directory(entry.value);
        if (!dir.existsSync()) continue;
        final lower = dir.path.toLowerCase();
        if (!seenFolders.add(lower)) continue;

        // For Roaming AppData, measure individual top-level subfolders
        if (entry.key == 'Roaming Cache') {
          try {
            for (final child in dir.listSync(followLinks: false)) {
              if (child is! Directory) continue;
              final size = _measureFolderCapped(child);
              if (size >= minBytes) {
                foundFolders.add(
                  LargeStorageItem(
                    name: p.basename(child.path),
                    fullPath: child.path,
                    sizeBytes: size,
                    isDirectory: true,
                    category: 'AppData Folder',
                  ),
                );
              }
            }
          } catch (_) {}
          continue;
        }

        final size = _measureFolderCapped(dir);
        if (size >= minBytes) {
          foundFolders.add(
            LargeStorageItem(
              name: '${entry.key} (${p.basename(dir.path)})',
              fullPath: dir.path,
              sizeBytes: size,
              isDirectory: true,
              category: 'Heavy Folder',
            ),
          );
        }
      }

      foundFolders.sort((a, b) => b.sizeBytes.compareTo(a.sizeBytes));

      return LargeHuntReport(
        largestFiles: foundFiles.take(maxResults).toList(),
        largestFolders: foundFolders.take(maxResults).toList(),
        scannedFilesCount: scanned,
      );
    });
  }

  Future<void> revealInExplorer(String fullPath) async {
    if (!Platform.isWindows) return;
    await Process.run(
      'explorer.exe',
      <String>['/select,$fullPath'],
      runInShell: false,
    );
  }

  Future<bool> deleteItemSafely(LargeStorageItem item) async {
    if (!Platform.isWindows) return false;
    final lower = item.fullPath.toLowerCase();
    for (final forbidden in _forbiddenDeletePrefixes) {
      if (lower == forbidden ||
          (lower.startsWith('$forbidden\\') &&
              !lower.contains('minidump') &&
              !lower.contains('temp'))) {
        return false;
      }
    }

    try {
      if (item.isDirectory) {
        final dir = Directory(item.fullPath);
        if (await dir.exists()) {
          await dir.delete(recursive: true);
        }
      } else {
        final file = File(item.fullPath);
        if (await file.exists()) {
          await file.delete();
        }
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  static int _measureFolderCapped(Directory root) {
    int total = 0;
    int files = 0;
    final stack = <Directory>[root];
    while (stack.isNotEmpty && files < _maxFilesPerFolderMeasure) {
      final current = stack.removeLast();
      try {
        for (final entity in current.listSync(followLinks: false)) {
          if (files >= _maxFilesPerFolderMeasure) break;
          if (entity is Link) continue;
          if (entity is File) {
            files++;
            try {
              total += entity.lengthSync();
            } catch (_) {}
          } else if (entity is Directory) {
            stack.add(entity);
          }
        }
      } catch (_) {}
    }
    return total;
  }

  static String _classifyFile(String filePath) {
    final ext = p.extension(filePath).toLowerCase();
    if (ext == '.dmp' || ext == '.hdmp' || ext == '.mdmp') {
      return 'Crash Dump';
    }
    if (ext == '.iso' || ext == '.img' || ext == '.vhd' || ext == '.vhdx') {
      return 'Disk Image / ISO';
    }
    if (ext == '.exe' || ext == '.msi' || ext == '.msix') {
      return 'Installer';
    }
    if (ext == '.zip' || ext == '.rar' || ext == '.7z' || ext == '.tar') {
      return 'Archive';
    }
    if (ext == '.mp4' || ext == '.mkv' || ext == '.mov' || ext == '.avi') {
      return 'Video / Media';
    }
    if (filePath.toLowerCase().contains('.gradle') ||
        filePath.toLowerCase().contains('android') ||
        filePath.toLowerCase().contains('pub')) {
      return 'Dev Cache';
    }
    return 'Large File';
  }
}
