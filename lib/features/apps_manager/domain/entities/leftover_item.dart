import 'package:equatable/equatable.dart';

enum LeftoverKind { folder, file, registryKey }

/// Something the uninstaller left behind. Always shown for review before
/// anything is deleted.
class LeftoverItem extends Equatable {
  const LeftoverItem({
    required this.path,
    required this.kind,
    required this.label,
    this.estimatedBytes,
  });

  final String path;
  final LeftoverKind kind;
  final String label;
  final int? estimatedBytes;

  String get sizeLabel {
    final int? bytes = estimatedBytes;
    if (bytes == null || bytes <= 0) return '—';
    final double mb = bytes / (1024 * 1024);
    if (mb >= 1024) return '${(mb / 1024).toStringAsFixed(2)} GB';
    return '${mb < 1 ? bytes ~/ 1024 : mb.round()} ${mb < 1 ? "KB" : "MB"}';
  }

  @override
  List<Object?> get props => <Object?>[path, kind, label, estimatedBytes];
}
