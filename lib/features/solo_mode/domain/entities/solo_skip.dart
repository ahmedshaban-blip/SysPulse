import 'package:equatable/equatable.dart';

enum SoloSkipReason { protected, freezeFailed, closeFailed }

/// One thing Solo Mode refused or could not do, named so the page can show it.
class SoloSkip extends Equatable {
  const SoloSkip({required this.executableName, required this.reason});

  final String executableName;
  final SoloSkipReason reason;

  @override
  List<Object?> get props => <Object?>[executableName, reason];
}
