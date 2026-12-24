import 'package:equatable/equatable.dart';

import 'solo_mode.dart';
import 'solo_skip.dart';

/// A running session: what was picked, and what actually happened.
class SoloSession extends Equatable {
  const SoloSession({
    this.mode = SoloMode.freeze,
    this.isActive = false,
    this.selected = const <String>{},
    this.allowList = const <String>{},
    this.frozen = const <String>{},
    this.closed = const <String>{},
    this.skipped = const <SoloSkip>[],
    this.closePlan = const <String, List<int>>{},
    this.startedAt,
  });

  final SoloMode mode;
  final bool isActive;
  final Set<String> selected;
  final Set<String> allowList;
  final Set<String> frozen;
  final Set<String> closed;
  final List<SoloSkip> skipped;

  /// What Close mode will end, computed before anything is ended.
  final Map<String, List<int>> closePlan;

  final DateTime? startedAt;

  SoloSession copyWith({
    SoloMode? mode,
    bool? isActive,
    Set<String>? selected,
    Set<String>? allowList,
    Set<String>? frozen,
    Set<String>? closed,
    List<SoloSkip>? skipped,
    Map<String, List<int>>? closePlan,
    DateTime? startedAt,
    bool clearStartedAt = false,
  }) {
    return SoloSession(
      mode: mode ?? this.mode,
      isActive: isActive ?? this.isActive,
      selected: selected ?? this.selected,
      allowList: allowList ?? this.allowList,
      frozen: frozen ?? this.frozen,
      closed: closed ?? this.closed,
      skipped: skipped ?? this.skipped,
      closePlan: closePlan ?? this.closePlan,
      startedAt: clearStartedAt ? null : (startedAt ?? this.startedAt),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        mode,
        isActive,
        selected,
        allowList,
        frozen,
        closed,
        skipped,
        closePlan,
        startedAt,
      ];
}
