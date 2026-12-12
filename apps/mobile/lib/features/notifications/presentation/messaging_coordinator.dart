import 'dart:async';
import 'dart:io';

import 'package:gamiya/features/notifications/domain/foreground_message.dart';
import 'package:gamiya/features/notifications/domain/local_notification_presenter.dart';
import 'package:gamiya/features/notifications/domain/messaging_gateway.dart';
import 'package:gamiya/features/notifications/domain/notification_intent.dart';
import 'package:gamiya/features/notifications/domain/notification_repository.dart';

/// Owns the app-lifetime messaging subscriptions exactly once: foreground
/// presentation, tap routing, token refresh, and cold-start handling.
class MessagingCoordinator {
  new({
    required this._gateway,
    required this._repository,
    required this._presenter,
  });

  final MessagingGateway _gateway;
  final NotificationRepository _repository;
  final LocalNotificationPresenter _presenter;

  /// Installed by the app widget; receives validated navigation intents.
  void Function(NotificationIntent intent)? onNavigate;

  /// Called when a foreground message arrives (e.g. to refresh the inbox).
  void Function()? onForegroundMessage;

  final List<StreamSubscription<dynamic>> _subscriptions = [];
  bool _started = false;
  String? _lastToken;
  String? _locale;

  bool get isAvailable => _gateway.isAvailable;

  /// FCM platform label stored with the token.
  String get platform {
    if (Platform.isIOS) return 'ios';
    return 'android';
  }

  void start() {
    if (_started || !_gateway.isAvailable) return;
    _started = true;

    _subscriptions.add(
      _gateway.onTokenRefresh.listen((token) {
        unawaited(_registerToken(token));
      }),
    );
    _subscriptions.add(
      _gateway.onMessage.listen((message) {
        unawaited(_presentForeground(message));
        onForegroundMessage?.call();
      }),
    );
    _subscriptions.add(
      _gateway.onMessageOpenedApp.listen((data) {
        final intent = NotificationIntent.fromPushData(data);
        if (intent != null) onNavigate?.call(intent);
      }),
    );
    unawaited(
      _gateway.getInitialMessage().then((data) {
        if (data == null) return;
        final intent = NotificationIntent.fromPushData(data);
        if (intent != null) onNavigate?.call(intent);
      }),
    );
  }

  Future<void> _presentForeground(ForegroundMessage message) async {
    final title = message.title;
    final body = message.body;
    if (title == null || body == null) return;
    final notificationId = message.data['notification_id'] as String? ?? '';
    final id = notificationId.hashCode;
    try {
      await _presenter.present(id: id, title: title, body: body);
    } on Object {
      // Foreground presentation is best-effort; the inbox row is durable.
    }
  }

  Future<void> _registerToken(String token) async {
    _lastToken = token;
    try {
      await _repository.registerToken(
        token: token,
        platform: platform,
        locale: _locale,
      );
    } on Object {
      // Registration retries on the next refresh/sign-in opportunity.
    }
  }

  /// Registers the current token when permission was already granted.
  Future<void> ensureRegistered({required String locale}) async {
    _locale = locale;
    if (!_gateway.isAvailable) return;
    if (!await _gateway.isPermissionGranted()) return;
    final token = await _gateway.getToken();
    if (token != null) await _registerToken(token);
  }

  /// Requests permission (from explicit user action) and registers.
  /// Returns true when permission ended up granted.
  Future<bool> requestPermissionAndRegister({required String locale}) async {
    _locale = locale;
    if (!_gateway.isAvailable) return false;
    if (!await _gateway.requestPermission()) return false;
    final token = await _gateway.getToken();
    if (token != null) await _registerToken(token);
    return true;
  }

  /// Detaches the current device token before sign-out. Best effort.
  Future<void> handleSignOut() async {
    final token = _lastToken;
    _lastToken = null;
    if (token == null) return;
    try {
      await _repository.unregisterToken(token);
    } on Object {
      // The next account overwrites the token row on its own registration.
    }
  }

  Future<void> dispose() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    _subscriptions.clear();
    _started = false;
  }
}
