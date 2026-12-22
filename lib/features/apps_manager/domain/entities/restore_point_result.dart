/// What came back from the restore-point gate.
///
/// Only [created] lets a system-component removal continue. Everything else
/// stops the removal, including a checkpoint call that reported success: a zero
/// exit is not proof that a restore point exists.
enum RestorePointOutcome {
  created,
  notCreated,
  protectionDisabled,
  queryFailed,
  needsElevation,
  unsupported,
}

class RestorePointResult {
  const RestorePointResult(
    this.outcome, {
    this.createdAt,
    this.existingPoints = 0,
    this.detail,
  });

  final RestorePointOutcome outcome;

  /// Timestamp of the point that was verified as newer than the request.
  final DateTime? createdAt;

  /// How many restore points existed before the request, for the message.
  final int existingPoints;

  final String? detail;

  bool get isVerified => outcome == RestorePointOutcome.created;

  @override
  String toString() => 'RestorePointResult($outcome, at: $createdAt, '
      'existing: $existingPoints, detail: $detail)';
}
