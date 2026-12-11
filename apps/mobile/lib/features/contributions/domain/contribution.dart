/// A member's contribution to one payout round.
///
/// Rows come from the `contributions` table (round ledger) or from the
/// `my_dues()` RPC (the caller's outstanding dues, which names the gamiya and
/// round number instead of the contributing member).
class Contribution {
  const new({
    required this.id,
    required this.gamiyaId,
    required this.roundId,
    required this.userId,
    required this.amount,
    required this.status,
    required this.dueDate,
    required this.memberName,
    this.gamiyaName,
    this.roundNumber,
    this.rejectReason,
    this.overdue = false,
  });

  factory fromJson(Map<String, dynamic> json) => Contribution(
    id: (json['id'] ?? json['contribution_id']) as String,
    gamiyaId: json['gamiya_id'] as String,
    roundId: json['round_id'] as String,
    userId: json['user_id'] as String?,
    amount: (json['amount'] as num).toInt(),
    status: json['status'] as String,
    dueDate: DateTime.parse(json['due_date'] as String),
    memberName: json['display_name'] as String?,
    gamiyaName: json['gamiya_name'] as String?,
    roundNumber: (json['round_number'] as num?)?.toInt(),
    rejectReason: json['reject_reason'] as String?,
    overdue: json['overdue'] as bool? ?? false,
  );

  final String id;
  final String gamiyaId;
  final String roundId;
  final String? userId;
  final int amount;
  final String status;
  final DateTime dueDate;
  final String? memberName;
  final String? gamiyaName;
  final int? roundNumber;
  final String? rejectReason;
  final bool overdue;

  /// True when a previously claimed payment was rejected and the row returned
  /// to `pending` with its rejection reason retained for the audit trail.
  bool get hasRejectedClaim =>
      status == 'pending' && (rejectReason?.isNotEmpty ?? false);

  Contribution withStatus(String nextStatus) => Contribution(
    id: id,
    gamiyaId: gamiyaId,
    roundId: roundId,
    userId: userId,
    amount: amount,
    status: nextStatus,
    dueDate: dueDate,
    memberName: memberName,
    gamiyaName: gamiyaName,
    roundNumber: roundNumber,
    rejectReason: nextStatus == 'claimed' ? null : rejectReason,
    overdue: overdue,
  );
}
