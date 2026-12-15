/// One contribution row returned by `ledger_export` (organizer only).
class LedgerRow {
  const new({
    required this.roundNumber,
    required this.dueDate,
    required this.payerId,
    required this.payerName,
    required this.recipientId,
    required this.recipientName,
    required this.amount,
    required this.status,
    this.claimedAt,
    this.confirmedAt,
  });

  factory fromJson(Map<String, dynamic> json) => LedgerRow(
    roundNumber: (json['round_number'] as num).toInt(),
    dueDate: DateTime.parse(json['due_date'] as String),
    payerId: json['payer_id'] as String,
    payerName: json['payer_name'] as String,
    recipientId: json['recipient_id'] as String,
    recipientName: json['recipient_name'] as String,
    amount: (json['amount'] as num).toInt(),
    status: json['status'] as String,
    claimedAt: json['claimed_at'] == null
        ? null
        : DateTime.parse(json['claimed_at'] as String),
    confirmedAt: json['confirmed_at'] == null
        ? null
        : DateTime.parse(json['confirmed_at'] as String),
  );

  final int roundNumber;
  final DateTime dueDate;
  final String payerId;
  final String payerName;
  final String recipientId;
  final String recipientName;
  final int amount;
  final String status;
  final DateTime? claimedAt;
  final DateTime? confirmedAt;
}
