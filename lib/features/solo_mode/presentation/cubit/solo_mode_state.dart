import 'package:equatable/equatable.dart';

import '../../domain/entities/solo_group.dart';
import '../../domain/entities/solo_session.dart';

class SoloModeState extends Equatable {
  const SoloModeState({
    this.groups = const <SoloGroup>[],
    this.session = const SoloSession(),
    this.isBusy = false,
    this.statusMessage,
  });

  final List<SoloGroup> groups;
  final SoloSession session;
  final bool isBusy;

  /// What happened last, in the user's words.
  final String? statusMessage;

  int get frozenCount => session.frozen.length;
  int get closedCount => session.closed.length;
  int get selectedCount => session.selected.length;

  SoloModeState copyWith({
    List<SoloGroup>? groups,
    SoloSession? session,
    bool? isBusy,
    String? statusMessage,
    bool clearStatus = false,
  }) {
    return SoloModeState(
      groups: groups ?? this.groups,
      session: session ?? this.session,
      isBusy: isBusy ?? this.isBusy,
      statusMessage: clearStatus ? null : (statusMessage ?? this.statusMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[groups, session, isBusy, statusMessage];
}
