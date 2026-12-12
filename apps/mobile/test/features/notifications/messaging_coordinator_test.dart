import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gamiya/features/notifications/domain/foreground_message.dart';
import 'package:gamiya/features/notifications/domain/local_notification_presenter.dart';
import 'package:gamiya/features/notifications/domain/messaging_gateway.dart';
import 'package:gamiya/features/notifications/domain/notification_intent.dart';
import 'package:gamiya/features/notifications/domain/notification_item.dart';
import 'package:gamiya/features/notifications/domain/notification_preferences.dart';
import 'package:gamiya/features/notifications/domain/notification_repository.dart';
import 'package:gamiya/features/notifications/presentation/messaging_coordinator.dart';

final class _FakeGateway implements MessagingGateway {
  new({this.granted = true, this.initialData, this.throwsOnPermission = false});

  final Map<String, dynamic>? initialData;
  final bool throwsOnPermission;

  bool granted;
  String? token = 'token-1';
  final tokenRefresh = StreamController<String>();
  final messages = StreamController<ForegroundMessage>();
  final opened = StreamController<Map<String, dynamic>>();

  @override
  bool get isAvailable => true;

  @override
  Future<bool> requestPermission() async {
    if (throwsOnPermission) throw StateError('boom');
    return granted;
  }

  @override
  Future<bool> isPermissionGranted() async {
    if (throwsOnPermission) throw StateError('boom');
    return granted;
  }

  @override
  Future<String?> getToken() async => token;

  @override
  Stream<String> get onTokenRefresh => tokenRefresh.stream;

  @override
  Stream<ForegroundMessage> get onMessage => messages.stream;

  @override
  Stream<Map<String, dynamic>> get onMessageOpenedApp => opened.stream;

  @override
  Future<Map<String, dynamic>?> getInitialMessage() async => initialData;
}

final class _FakeRepository implements NotificationRepository {
  String? registeredToken;
  String? registeredPlatform;
  String? unregisteredToken;

  @override
  Stream<List<NotificationItem>> watchMine() => const Stream.empty();

  @override
  Future<void> registerToken({
    required String token,
    required String platform,
    String? locale,
  }) async {
    registeredToken = token;
    registeredPlatform = platform;
  }

  @override
  Future<void> unregisterToken(String token) async => unregisteredToken = token;

  @override
  Future<void> markRead(String notificationId) async {}

  @override
  Future<NotificationPreferences> fetchPreferences() async =>
      const NotificationPreferences();

  @override
  Future<void> setPreferences({
    required bool remindersEnabled,
    DateTime? mutedUntil,
  }) async {}
}

final class _FakePresenter implements LocalNotificationPresenter {
  final presented = <({String title, String body})>[];
  void Function(String? payload)? onTap;
  bool initialized = false;

  @override
  Future<void> initialize(void Function(String? payload) onTap) async {
    this.onTap = onTap;
    initialized = true;
  }

  @override
  Future<void> present({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async => presented.add((title: title, body: body));
}

MessagingCoordinator _coordinator(
  _FakeGateway gateway,
  _FakeRepository repository,
  _FakePresenter presenter,
) => MessagingCoordinator(
  gateway: gateway,
  repository: repository,
  presenter: presenter,
);

void main() {
  group('NotificationIntent.fromPushData', () {
    test('parses round and gamiya intents', () {
      const gamiyaId = '11111111-2222-3333-4444-555555555555';
      const roundId = 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee';
      expect(
        NotificationIntent.fromPushData({
          'gamiya_id': gamiyaId,
          'round_id': roundId,
        }),
        isA<RoundIntent>(),
      );
      expect(
        NotificationIntent.fromPushData({'gamiya_id': gamiyaId}),
        isA<GamiyaIntent>(),
      );
    });

    test('rejects malformed payloads', () {
      expect(NotificationIntent.fromPushData({}), isNull);
      expect(
        NotificationIntent.fromPushData({'gamiya_id': 'not-a-uuid'}),
        isNull,
      );
      expect(
        NotificationIntent.fromPushData({'gamiya_id': 'https://x.co/a'}),
        isNull,
      );
      expect(
        NotificationIntent.fromPushData({
          'gamiya_id': '11111111-2222-3333-4444-555555555555',
          'round_id': 'junk',
        }),
        isA<GamiyaIntent>(),
      );
    });
  });

  group('MessagingCoordinator', () {
    test('registers refreshed tokens and unregisters on sign-out', () async {
      final gateway = _FakeGateway();
      final repository = _FakeRepository();
      final coordinator = _coordinator(gateway, repository, _FakePresenter());
      addTearDown(coordinator.dispose);

      coordinator.start();
      await coordinator.ensureRegistered(locale: 'ar');
      expect(repository.registeredToken, 'token-1');
      expect(repository.registeredPlatform, isNotEmpty);

      gateway.tokenRefresh.add('token-2');
      await Future<void>.delayed(Duration.zero);
      expect(repository.registeredToken, 'token-2');

      await coordinator.handleSignOut();
      expect(repository.unregisteredToken, 'token-2');
    });

    test('does not register without permission', () async {
      final gateway = _FakeGateway(granted: false);
      final repository = _FakeRepository();
      final coordinator = _coordinator(gateway, repository, _FakePresenter());
      addTearDown(coordinator.dispose);

      await coordinator.ensureRegistered(locale: 'ar');
      expect(repository.registeredToken, isNull);
      expect(
        await coordinator.requestPermissionAndRegister(locale: 'en'),
        isFalse,
      );
      expect(repository.registeredToken, isNull);
    });

    test('presents foreground messages and routes taps', () async {
      final gateway = _FakeGateway();
      final repository = _FakeRepository();
      final presenter = _FakePresenter();
      final coordinator = _coordinator(gateway, repository, presenter);
      addTearDown(coordinator.dispose);

      final intents = <NotificationIntent>[];
      var foregroundCount = 0;
      coordinator
        ..onNavigate = intents.add
        ..onForegroundMessage = () {
          foregroundCount++;
        }
        ..start();

      gateway.messages.add(
        const ForegroundMessage(
          data: {'notification_id': 'n1'},
          title: 'Payment confirmed',
          body: 'Your contribution was confirmed.',
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(presenter.presented, hasLength(1));
      expect(foregroundCount, 1);

      gateway.opened.add(const {
        'gamiya_id': '11111111-2222-3333-4444-555555555555',
        'round_id': 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee',
      });
      await Future<void>.delayed(Duration.zero);
      expect(intents, hasLength(1));
      expect(intents.single, isA<RoundIntent>());
    });

    test('buffers a cold-start intent until navigation is ready', () async {
      final gateway = _FakeGateway(
        initialData: const {
          'gamiya_id': '11111111-2222-3333-4444-555555555555',
        },
      );
      final coordinator = _coordinator(
        gateway,
        _FakeRepository(),
        _FakePresenter(),
      );
      addTearDown(coordinator.dispose);

      coordinator.start();
      await Future<void>.delayed(Duration.zero);

      final intents = <NotificationIntent>[];
      coordinator
        ..onNavigate = intents.add
        ..flushPendingIntent();
      expect(intents, hasLength(1));
      expect(intents.single, isA<GamiyaIntent>());
    });

    test('swallows gateway failures instead of crashing', () async {
      final gateway = _FakeGateway(throwsOnPermission: true);
      final coordinator = _coordinator(
        gateway,
        _FakeRepository(),
        _FakePresenter(),
      );
      addTearDown(coordinator.dispose);

      await coordinator.ensureRegistered(locale: 'ar');
      expect(
        await coordinator.requestPermissionAndRegister(locale: 'ar'),
        isFalse,
      );
    });
  });
}
