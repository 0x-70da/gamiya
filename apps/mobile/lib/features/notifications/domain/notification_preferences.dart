/// User notification preferences (mirrors `notification_preferences`).
class NotificationPreferences {
  const new({this.remindersEnabled = true, this.mutedUntil});

  factory fromJson(Map<String, dynamic> json) => NotificationPreferences(
    remindersEnabled: json['reminders_enabled'] as bool? ?? true,
    mutedUntil: json['muted_until'] == null
        ? null
        : DateTime.parse(json['muted_until'] as String),
  );

  final bool remindersEnabled;
  final DateTime? mutedUntil;

  bool get isMuted => mutedUntil != null && mutedUntil!.isAfter(DateTime.now());
}
