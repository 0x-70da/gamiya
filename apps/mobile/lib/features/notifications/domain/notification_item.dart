/// A persisted notification addressed to the signed-in user.
class NotificationItem {
  const new({
    required this.id,
    required this.type,
    required this.createdAt,
    this.gamiyaId,
    this.gamiyaName,
    this.roundId,
    this.contributionId,
    this.stage,
    this.readAt,
  });

  factory fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>? ?? const {};
    return NotificationItem(
      id: json['id'] as String,
      type: json['type'] as String,
      gamiyaId: json['gamiya_id'] as String?,
      gamiyaName: json['gamiya_name'] as String?,
      roundId: data['round_id'] as String?,
      contributionId: data['contribution_id'] as String?,
      stage: data['stage'] as String?,
      readAt: json['read_at'] == null
          ? null
          : DateTime.parse(json['read_at'] as String),
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  final String id;
  final String type;
  final String? gamiyaId;
  final String? gamiyaName;
  final String? roundId;
  final String? contributionId;

  /// Reminder stage for `due_reminder` rows: `d2`, `d1`, or `d0`.
  final String? stage;
  final DateTime? readAt;
  final DateTime createdAt;

  bool get isUnread => readAt == null;
}
