import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:gamiya/core/supabase/supabase_client_provider.dart';
import 'package:gamiya/features/notifications/data/firebase_messaging_gateway.dart';
import 'package:gamiya/features/notifications/data/flutter_local_notification_presenter.dart';
import 'package:gamiya/features/notifications/data/supabase_notification_repository.dart';
import 'package:gamiya/features/notifications/domain/local_notification_presenter.dart';
import 'package:gamiya/features/notifications/domain/messaging_gateway.dart';
import 'package:gamiya/features/notifications/domain/notification_item.dart';
import 'package:gamiya/features/notifications/domain/notification_preferences.dart';
import 'package:gamiya/features/notifications/domain/notification_repository.dart';
import 'package:gamiya/features/notifications/presentation/messaging_coordinator.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'notification_providers.g.dart';

/// Provides the notification repository used by notification screens.
@Riverpod(keepAlive: true)
NotificationRepository notificationRepository(Ref ref) =>
    SupabaseNotificationRepository(() => ref.read(supabaseClientProvider));

/// Provides the FCM gateway, or a no-op when Firebase is not initialized.
@Riverpod(keepAlive: true)
MessagingGateway messagingGateway(Ref ref) {
  if (Firebase.apps.isEmpty) return UnavailableMessagingGateway();
  return FirebaseMessagingGateway(
    FirebaseMessaging.instance,
    isAvailable: true,
  );
}

/// Provides the foreground local-notification presenter.
@Riverpod(keepAlive: true)
LocalNotificationPresenter localNotificationPresenter(Ref ref) =>
    FlutterLocalNotificationPresenter(FlutterLocalNotificationsPlugin());

/// Owns messaging subscriptions for the app's lifetime.
@Riverpod(keepAlive: true)
MessagingCoordinator messagingCoordinator(Ref ref) {
  final coordinator = MessagingCoordinator(
    gateway: ref.watch(messagingGatewayProvider),
    repository: ref.watch(notificationRepositoryProvider),
    presenter: ref.watch(localNotificationPresenterProvider),
  );
  ref.onDispose(coordinator.dispose);
  coordinator
    ..onForegroundMessage = () {
      ref.invalidate(myNotificationsProvider);
    }
    ..start();
  return coordinator;
}

/// Streams the signed-in user's notifications, newest first.
@riverpod
Stream<List<NotificationItem>> myNotifications(Ref ref) =>
    ref.watch(notificationRepositoryProvider).watchMine();

/// Loads the signed-in user's notification preferences.
@riverpod
Future<NotificationPreferences> notificationPreferences(Ref ref) =>
    ref.watch(notificationRepositoryProvider).fetchPreferences();
