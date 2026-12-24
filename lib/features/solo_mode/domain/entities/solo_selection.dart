import 'package:equatable/equatable.dart';

import 'solo_mode.dart';

/// What the user picked, as it is stored between launches.
class SoloSelection extends Equatable {
  const SoloSelection({
    this.selected = const <String>{},
    this.allowList = const <String>{},
    this.mode = SoloMode.freeze,
  });

  final Set<String> selected;
  final Set<String> allowList;
  final SoloMode mode;

  SoloSelection copyWith({
    Set<String>? selected,
    Set<String>? allowList,
    SoloMode? mode,
  }) {
    return SoloSelection(
      selected: selected ?? this.selected,
      allowList: allowList ?? this.allowList,
      mode: mode ?? this.mode,
    );
  }

  @override
  List<Object?> get props => <Object?>[selected, allowList, mode];
}
