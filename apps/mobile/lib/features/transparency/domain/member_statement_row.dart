/// Per-member totals returned by `member_statement`.
class MemberStatementRow {
  const new({
    required this.userId,
    required this.displayName,
    required this.role,
    required this.paidCount,
    required this.paidAmount,
    required this.pendingCount,
    required this.pendingAmount,
    required this.toReceiveCount,
    required this.toReceiveAmount,
    this.nextReceiveDue,
  });

  factory fromJson(Map<String, dynamic> json) => MemberStatementRow(
    userId: json['user_id'] as String,
    displayName: json['display_name'] as String,
    role: json['role'] as String,
    paidCount: (json['paid_count'] as num).toInt(),
    paidAmount: (json['paid_amount'] as num).toInt(),
    pendingCount: (json['pending_count'] as num).toInt(),
    pendingAmount: (json['pending_amount'] as num).toInt(),
    toReceiveCount: (json['to_receive_count'] as num).toInt(),
    toReceiveAmount: (json['to_receive_amount'] as num).toInt(),
    nextReceiveDue: json['next_receive_due'] == null
        ? null
        : DateTime.parse(json['next_receive_due'] as String),
  );

  final String userId;
  final String displayName;
  final String role;
  final int paidCount;
  final int paidAmount;
  final int pendingCount;
  final int pendingAmount;
  final int toReceiveCount;
  final int toReceiveAmount;
  final DateTime? nextReceiveDue;
}
