import 'package:gamiya/core/errors/app_error_mapper.dart';
import 'package:gamiya/features/notifications/domain/notification_item.dart';
import 'package:gamiya/features/notifications/domain/notification_preferences.dart';
import 'package:gamiya/features/notifications/domain/notification_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase implementation of [NotificationRepository].
///
/// The client is resolved lazily so constructing the repository (e.g. from
/// the messaging coordinator at app start) never touches an uninitialized
/// Supabase instance.
class SupabaseNotificationRepository implements NotificationRepository {
  const new(this._clientOf);

  final SupabaseClient Function() _clientOf;

  SupabaseClient get _client => _clientOf();

  @override
  Stream<List<NotificationItem>> watchMine() {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return Stream.value(const []);
    return _client
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('created_at')
        .asyncMap((rows) async {
          try {
            return await _attachGamiyaNames(rows);
          } on Object catch (error) {
            throw mapException(error);
          }
        });
  }

  Future<List<NotificationItem>> _attachGamiyaNames(
    List<Map<String, dynamic>> rows,
  ) async {
    if (rows.isEmpty) return [];
    final gamiyaIds = rows
        .map((row) => row['gamiya_id'] as String?)
        .nonNulls
        .toSet();
    final names = <String, String>{};
    if (gamiyaIds.isNotEmpty) {
      final gamiyas = await _client
          .from('gamiyas')
          .select('id, name')
          .inFilter('id', gamiyaIds.toList());
      for (final gamiya in gamiyas) {
        names[gamiya['id'] as String] = gamiya['name'] as String;
      }
    }
    final items = [
      for (final row in rows)
        NotificationItem.fromJson({
          ...row,
          'gamiya_name': names[row['gamiya_id']],
        }),
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  @override
  Future<void> registerToken({
    required String token,
    required String platform,
    String? locale,
  }) => _run(
    () => _client.rpc<void>(
      'register_device_token',
      params: {'p_token': token, 'p_platform': platform, 'p_locale': locale},
    ),
  );

  @override
  Future<void> unregisterToken(String token) => _run(
    () => _client.rpc<void>(
      'unregister_device_token',
      params: {'p_token': token},
    ),
  );

  @override
  Future<void> markRead(String notificationId) => _run(
    () => _client.rpc<void>(
      'mark_notification_read',
      params: {'p_notification_id': notificationId},
    ),
  );

  @override
  Future<NotificationPreferences> fetchPreferences() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return const NotificationPreferences();
      final row = await _client
          .from('notification_preferences')
          .select('reminders_enabled, muted_until')
          .eq('user_id', userId)
          .maybeSingle();
      if (row == null) return const NotificationPreferences();
      return NotificationPreferences.fromJson(row);
    } on Object catch (error) {
      throw mapException(error);
    }
  }

  @override
  Future<void> setPreferences({
    required bool remindersEnabled,
    DateTime? mutedUntil,
  }) => _run(
    () => _client.rpc<void>(
      'set_notification_preferences',
      params: {
        'p_reminders_enabled': remindersEnabled,
        'p_muted_until': mutedUntil?.toUtc().toIso8601String(),
      },
    ),
  );

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } on Object catch (error) {
      throw mapException(error);
    }
  }
}
