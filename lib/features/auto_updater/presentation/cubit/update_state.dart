import 'package:equatable/equatable.dart';

import '../../domain/entities/release_info.dart';

/// Where the update check stands right now.
enum UpdateStatus {
  /// Nothing found, nothing asked, nothing to say.
  idle,

  /// A check is in flight.
  checking,

  /// A newer release is waiting for an answer, so the dialog is up.
  updateAvailable,

  /// The dialog was answered or closed; this launch stays quiet.
  dismissed,
}

class UpdateState extends Equatable {
  const UpdateState({
    this.status = UpdateStatus.idle,
    this.release,
    this.snoozedUntil,
  });

  final UpdateStatus status;
  final ReleaseInfo? release;

  /// Set when the user picked "Later", so the UI can say when it will ask
  /// again without re-reading the store.
  final DateTime? snoozedUntil;

  /// Only a release waiting for an answer puts a dialog on screen.
  bool get isDialogVisible =>
      status == UpdateStatus.updateAvailable && release != null;

  UpdateState copyWith({
    UpdateStatus? status,
    ReleaseInfo? release,
    DateTime? snoozedUntil,
    bool clearRelease = false,
    bool clearSnooze = false,
  }) {
    return UpdateState(
      status: status ?? this.status,
      release: clearRelease ? null : (release ?? this.release),
      snoozedUntil: clearSnooze ? null : (snoozedUntil ?? this.snoozedUntil),
    );
  }

  @override
  List<Object?> get props => <Object?>[status, release, snoozedUntil];
}
