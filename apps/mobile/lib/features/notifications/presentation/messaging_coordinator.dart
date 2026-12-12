import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:gamiya/features/notifications/domain/foreground_message.dart';
import 'package:gamiya/features/notifications/domain/local_notification_presenter.dart';
import 'package:gamiya/features/notifications/domain/messaging_gateway.dart';
import 'package:gamiya/features/notifications/domain/notification_intent.dart';
import 'package:gamiya/features/notifications/domain/notification_repository.dart';

/// Owns the app-lifetime messaging subscriptions exactly once: foreground
/// presentation, tap routing, token refresh, and cold-start handling.
///
/// Every gateway interaction is best-effort: a broken Firebase setup must
/// degrade to "push disabled", never crash the app.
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
  NotificationIntent? _pendingIntent;

  bool get isAvailable => _gateway.isAvailable;

  /// FCM platform label stored with the token.
  String get platform {
    if (Platform.isIOS) return 'ios';
    return 'android';
  }

  /// Routes an intent now, or buffers it until navigation is ready (cold
  /// start before the router/auth state settles).
  void _route(NotificationIntent intent) {
    final navigate = onNavigate;
    if (navigate != null) {
      navigate(intent);
    } else {
      _pendingIntent = intent;
    }
  }

  /// Delivers a buffered cold-start intent once navigation is available.
  void flushPendingIntent() {
    final pending = _pendingIntent;
    final navigate = onNavigate;
    if (pending != null && navigate != null) {
      _pendingIntent = null;
      navigate(pending);
    }
  }

  void _handleLocalTap(String? payload) {
    if (payload == null) return;
    try {
      final decoded = jsonDecode(payload);
      if (decoded is! Map<String, dynamic>) return;
      final intent = NotificationIntent.fromPushData(decoded);
      if (intent != null) _route(intent);
    } on Object {
      // Malformed payload: ignore the tap.
    }
  }

  void start() {
    if (_started || !_gateway.isAvailable) return;
    _started = true;

    unawaited(_presenter.initialize(_handleLocalTap).catchError((Object _) {}));
    _subscriptions.add(
      _gateway.onTokenRefresh.listen((token) {
        unawaited(_registerToken(token));
      }, onError: (Object _, StackTrace _) {}),
    );
    _subscriptions.add(
      _gateway.onMessage.listen((message) {
        unawaited(_presentForeground(message));
        onForegroundMessage?.call();
      }, onError: (Object _, StackTrace _) {}),
    );
    _subscriptions.add(
      _gateway.onMessageOpenedApp.listen((data) {
        final intent = NotificationIntent.fromPushData(data);
        if (intent != null) _route(intent);
      }, onError: (Object _, StackTrace _) {}),
    );
    unawaited(
      _gateway
          .getInitialMessage()
          .then((data) {
            if (data == null) return;
            final intent = NotificationIntent.fromPushData(data);
            if (intent != null) _route(intent);
          })
          .catchError((Object _) {}),
    );
  }

  Future<void> _presentForeground(ForegroundMessage message) async {
    final title = message.title;
    final body = message.body;
    if (title == null || body == null) return;
    final rawId = message.data['notification_id'];
    final notificationId = rawId is String ? rawId : '';
    try {
      await _presenter.present(
        id: notificationId.hashCode,
        title: title,
        body: body,
        payload: jsonEncode(message.data),
      );
    } on Object {
      // Foreground presentation is best-effort; the inbox row is durable.
    }
  }

  Future<void> _registerToken(String token) async {
    try {
      await _repository.registerToken(
        token: token,
        platform: platform,
        locale: _locale,
      );
      _lastToken = token;
    } on Object {
      // Registration retries on the next refresh/sign-in opportunity.
    }
  }

  /// Registers the current token when permission was already granted.
  Future<void> ensureRegistered({required String locale}) async {
    _locale = locale;
    if (!_gateway.isAvailable) return;
    try {
      if (!await _gateway.isPermissionGranted()) return;
      final token = await _gateway.getToken();
      if (token != null) await _registerToken(token);
    } on Object {
      // Broken Firebase setup: push stays disabled, app keeps running.
    }
  }

  /// Requests permission (from explicit user action) and registers.
  /// Returns true when permission ended up granted.
  Future<bool> requestPermissionAndRegister({required String locale}) async {
    _locale = locale;
    if (!_gateway.isAvailable) return false;
    try {
      if (!await _gateway.requestPermission()) return false;
      final token = await _gateway.getToken();
      if (token != null) await _registerToken(token);
      return true;
    } on Object {
      return false;
    }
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
