/// Editable, non-sensitive profile fields used by the app.
class UserProfile {
  const new({
    required this.id,
    required this.displayName,
    required this.locale,
    this.phone,
  });
  factory fromJson(Map<String, dynamic> json) => UserProfile(
    id: json['id'] as String,
    displayName: json['display_name'] as String,
    phone: json['phone'] as String?,
    locale: json['locale'] as String,
  );

  final String id;
  final String displayName;
  final String? phone;
  final String locale;

  UserProfile copyWith({
    String? displayName,
    String? phone,
    String? locale,
    bool clearPhone = false,
  }) => UserProfile(
    id: id,
    displayName: displayName ?? this.displayName,
    phone: clearPhone ? null : phone ?? this.phone,
    locale: locale ?? this.locale,
  );
}
