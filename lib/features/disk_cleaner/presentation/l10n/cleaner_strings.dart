import '../../../settings/domain/entities/app_language.dart';
import 'cleaner_strings_ar.dart';
import 'cleaner_strings_en.dart';

/// Every word the Disk Cleaner says.
class CleanerStrings {
  const CleanerStrings({
    required this.junkTitle,
    required this.hunterTitle,
    required this.scanDrive,
    required this.scanningDrive,
    required this.cleaning,
    required this.cleanSelected,
    required this.cleanupComplete,
    required this.scanJunkNote,
    required this.junkSection,
    required this.minSize,
    required this.showTop,
    required this.topN,
    required this.hunting,
    required this.hunt,
    required this.scanned,
    required this.largestFiles,
    required this.largestFilesEmpty,
    required this.heaviestFolders,
    required this.foldersEmpty,
    required this.openInExplorer,
    required this.deletePermanently,
    required this.deleteTitle,
    required this.file,
    required this.folder,
    required this.deleteBody,
    required this.cancel,
    required this.scanPrompt,
    required this.riskSafe,
    required this.riskModerate,
    required this.itemSubtitle,
    required this.sizeMb,
    required this.selectedLine,
    required this.deleted,
    required this.deleteFailed,
    required this.size50,
    required this.size100,
    required this.size250,
    required this.size500,
    required this.size1gb,
  });

  final String junkTitle;
  final String hunterTitle;
  final String scanDrive;
  final String scanningDrive;
  final String cleaning;
  final String cleanSelected;
  final String cleanupComplete;
  final String scanJunkNote;
  final String junkSection;
  final String minSize;
  final String showTop;
  final String topN;
  final String hunting;
  final String hunt;
  final String scanned;
  final String largestFiles;
  final String largestFilesEmpty;
  final String heaviestFolders;
  final String foldersEmpty;
  final String openInExplorer;
  final String deletePermanently;
  final String deleteTitle;
  final String file;
  final String folder;
  final String deleteBody;
  final String cancel;
  final String scanPrompt;
  final String riskSafe;
  final String riskModerate;
  final String itemSubtitle;
  final String sizeMb;
  final String selectedLine;
  final String deleted;
  final String deleteFailed;
  final String size50;
  final String size100;
  final String size250;
  final String size500;
  final String size1gb;

  static CleanerStrings of(AppLanguage language) {
    switch (language) {
      case AppLanguage.arabic:
        return arabicCleanerStrings;
      case AppLanguage.english:
        return englishCleanerStrings;
    }
  }
}
