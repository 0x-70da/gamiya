import 'package:gamiya/features/notifications/domain/notification_item.dart';
import 'package:gamiya/features/notifications/domain/notification_preferences.dart';

/// Data access contract for notifications, device tokens, and preferences.
abstract interface class NotificationRepository {
  /// Streams the signed-in user's notifications, newest first.
  Stream<List<NotificationItem>> watchMine();

  /// Registers (or reassigns) an FCM device token for the signed-in user.
  Future<void> registerToken({
    required String token,
    required String platform,
    String? locale,
  });

  /// Removes the signed-in user's device token. Idempotent.
  Future<void> unregisterToken(String token);

  /// Marks one of the signed-in user's notifications as read. Idempotent.
  Future<void> markRead(String notificationId);

  /// Loads the signed-in user's preferences (defaults when unset).
  Future<NotificationPreferences> fetchPreferences();

  /// Persists the signed-in user's preferences.
  Future<void> setPreferences({
    required bool remindersEnabled,
    DateTime? mutedUntil,
  });
}
