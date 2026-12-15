/// One row of the gamiya activity feed.
class ActivityFeedItem {
  const new({
    required this.id,
    required this.gamiyaId,
    required this.eventType,
    required this.payload,
    required this.createdAt,
    this.actorId,
    this.actorName,
  });

  factory fromJson(Map<String, dynamic> json) => ActivityFeedItem(
    id: json['id'] as String,
    gamiyaId: json['gamiya_id'] as String,
    actorId: json['actor_id'] as String?,
    actorName: json['actor_name'] as String?,
    eventType: json['event_type'] as String,
    payload: json['payload'] as Map<String, dynamic>? ?? const {},
    createdAt: DateTime.parse(json['created_at'] as String),
  );

  final String id;
  final String gamiyaId;
  final String? actorId;
  final String? actorName;
  final String eventType;
  final Map<String, dynamic> payload;
  final DateTime createdAt;
}
