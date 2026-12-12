import 'package:gamiya/features/notifications/domain/foreground_message.dart';

/// Transport abstraction over Firebase Cloud Messaging.
///
/// Implemented by the Firebase gateway in the data layer; faked in tests.
/// All payloads surface as plain data maps so the coordinator never depends
/// on `firebase_messaging` types.
abstract interface class MessagingGateway {
  /// Whether Firebase is initialized and messaging is available.
  bool get isAvailable;

  /// Asks the user for notification permission. Returns true when granted
  /// (including provisional grants).
  Future<bool> requestPermission();

  /// Current permission state without prompting.
  Future<bool> isPermissionGranted();

  /// Current registration token, if any.
  Future<String?> getToken();

  /// Emits refreshed registration tokens.
  Stream<String> get onTokenRefresh;

  /// Foreground messages with display copy and data payload.
  Stream<ForegroundMessage> get onMessage;

  /// Messages whose notification was tapped while the app was backgrounded.
  Stream<Map<String, dynamic>> get onMessageOpenedApp;

  /// Cold-start message that launched the app, if any.
  Future<Map<String, dynamic>?> getInitialMessage();
}
