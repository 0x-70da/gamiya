import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:gamiya/features/notifications/domain/local_notification_presenter.dart';

/// Android notification channel used by both FCM display and foreground
/// presentation, so foreground and background messages look identical.
const gamiyaChannelId = 'gamiya_default';
const gamiyaChannelName = 'Gamiya';

/// [LocalNotificationPresenter] backed by `flutter_local_notifications`.
class FlutterLocalNotificationPresenter implements LocalNotificationPresenter {
  new(this._plugin);

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;
  void Function(String? payload)? _onTap;

  @override
  Future<void> initialize(void Function(String? payload) onTap) async {
    _onTap = onTap;
    await _ensureInitialized();
  }

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(
      settings: const InitializationSettings(android: android),
      onDidReceiveNotificationResponse: (response) =>
          _onTap?.call(response.payload),
    );
    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        gamiyaChannelId,
        gamiyaChannelName,
        description: 'إشعارات الدفع والجولات في جمعية',
        importance: Importance.high,
      ),
    );
    _initialized = true;
  }

  @override
  Future<void> present({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    await _ensureInitialized();
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          gamiyaChannelId,
          gamiyaChannelName,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
      ),
      payload: payload,
    );
  }
}
