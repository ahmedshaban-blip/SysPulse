import 'package:equatable/equatable.dart';

/// One row on the page: an app and every process of it that is running.
class SoloGroup extends Equatable {
  const SoloGroup({
    required this.executableName,
    required this.pids,
    required this.isSelected,
    required this.isAllowed,
    required this.isProtected,
  });

  final String executableName;
  final List<int> pids;
  final bool isSelected;
  final bool isAllowed;
  final bool isProtected;

  /// Kept by either list: the selection is what the user is working on, the
  /// allow list is what must never be touched.
  bool get isKept => isSelected || isAllowed;

  @override
  List<Object?> get props =>
      <Object?>[executableName, pids, isSelected, isAllowed, isProtected];
}
