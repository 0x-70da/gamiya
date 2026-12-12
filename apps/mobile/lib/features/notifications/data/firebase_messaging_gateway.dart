import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:gamiya/features/notifications/domain/foreground_message.dart';
import 'package:gamiya/features/notifications/domain/messaging_gateway.dart';

/// [MessagingGateway] used when Firebase was not initialized; a safe no-op.
class UnavailableMessagingGateway implements MessagingGateway {
  @override
  bool get isAvailable => false;

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<bool> isPermissionGranted() async => false;

  @override
  Future<String?> getToken() async => null;

  @override
  Stream<String> get onTokenRefresh => const Stream.empty();

  @override
  Stream<ForegroundMessage> get onMessage => const Stream.empty();

  @override
  Stream<Map<String, dynamic>> get onMessageOpenedApp => const Stream.empty();

  @override
  Future<Map<String, dynamic>?> getInitialMessage() async => null;
}

/// [MessagingGateway] backed by FlutterFire. When Firebase was not
/// initialized (no native config), every operation is a safe no-op.
class FirebaseMessagingGateway implements MessagingGateway {
  new(this._messaging, {required this.isAvailable});

  final FirebaseMessaging _messaging;

  @override
  final bool isAvailable;

  @override
  Future<bool> requestPermission() async {
    if (!isAvailable) return false;
    final settings = await _messaging.requestPermission();
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  @override
  Future<bool> isPermissionGranted() async {
    if (!isAvailable) return false;
    final settings = await _messaging.getNotificationSettings();
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  @override
  Future<String?> getToken() async {
    if (!isAvailable) return null;
    return await _messaging.getToken();
  }

  @override
  Stream<String> get onTokenRefresh {
    if (!isAvailable) return const Stream.empty();
    return _messaging.onTokenRefresh;
  }

  @override
  Stream<ForegroundMessage> get onMessage {
    if (!isAvailable) return const Stream.empty();
    return FirebaseMessaging.onMessage.map(
      (message) => ForegroundMessage(
        data: message.data,
        title: message.notification?.title,
        body: message.notification?.body,
      ),
    );
  }

  @override
  Stream<Map<String, dynamic>> get onMessageOpenedApp {
    if (!isAvailable) return const Stream.empty();
    return FirebaseMessaging.onMessageOpenedApp.map((message) => message.data);
  }

  @override
  Future<Map<String, dynamic>?> getInitialMessage() async {
    if (!isAvailable) return null;
    final message = await _messaging.getInitialMessage();
    return message?.data;
  }
}
