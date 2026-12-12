import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gamiya/features/notifications/domain/notification_item.dart';
import 'package:gamiya/features/notifications/domain/notification_preferences.dart';
import 'package:gamiya/features/notifications/domain/notification_repository.dart';
import 'package:gamiya/features/notifications/presentation/notification_center_screen.dart';
import 'package:gamiya/features/notifications/presentation/notification_providers.dart';
import 'package:gamiya/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

final class _FakeNotificationRepository implements NotificationRepository {
  new({this.items = const [], this.error = false, this.pending = false});
  final List<NotificationItem> items;
  final bool error;
  final bool pending;
  String? markedReadId;

  @override
  Stream<List<NotificationItem>> watchMine() async* {
    if (pending) await Completer<void>().future;
    if (error) throw StateError('boom');
    yield items;
  }

  @override
  Future<void> registerToken({
    required String token,
    required String platform,
    String? locale,
  }) async {}

  @override
  Future<void> unregisterToken(String token) async {}

  @override
  Future<void> markRead(String notificationId) async =>
      markedReadId = notificationId;

  @override
  Future<NotificationPreferences> fetchPreferences() async =>
      const NotificationPreferences();

  @override
  Future<void> setPreferences({
    required bool remindersEnabled,
    DateTime? mutedUntil,
  }) async {}
}

NotificationItem _item({
  required String type,
  String? stage,
  bool unread = true,
}) => NotificationItem(
  id: 'n-$type',
  type: type,
  gamiyaName: 'Savings Circle',
  stage: stage,
  readAt: unread ? null : DateTime(2026, 12, 12),
  createdAt: DateTime(2026, 12, 11, 10),
);

Future<void> _pump(
  WidgetTester tester, {
  required Locale locale,
  required _FakeNotificationRepository repository,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [notificationRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: const NotificationCenterScreen(),
      ),
    ),
  );
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('shows Arabic notifications and marks one read on tap', (
    tester,
  ) async {
    final repository = _FakeNotificationRepository(
      items: [
        _item(type: 'payment_confirmed'),
        _item(type: 'due_reminder', stage: 'd1', unread: false),
      ],
    );
    await _pump(tester, locale: const Locale('ar'), repository: repository);

    expect(find.text('تم تأكيد الدفع'), findsOneWidget);
    expect(find.textContaining('تم تأكيد مساهمتك'), findsOneWidget);
    expect(find.text('تذكير بالمساهمة'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('تم تأكيد الدفع'))),
      TextDirection.rtl,
    );

    await tester.tap(find.byKey(const Key('notification-n-payment_confirmed')));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(repository.markedReadId, 'n-payment_confirmed');
  });

  testWidgets('shows the English empty state', (tester) async {
    await _pump(
      tester,
      locale: const Locale('en'),
      repository: _FakeNotificationRepository(),
    );

    expect(find.text('No notifications yet.'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('No notifications yet.'))),
      TextDirection.ltr,
    );
  });

  testWidgets('shows a localized error with retry', (tester) async {
    await _pump(
      tester,
      locale: const Locale('en'),
      repository: _FakeNotificationRepository(error: true),
    );

    expect(find.text('Could not load notifications.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('shows populated English notifications in LTR', (tester) async {
    await _pump(
      tester,
      locale: const Locale('en'),
      repository: _FakeNotificationRepository(
        items: [_item(type: 'recipient_you')],
      ),
    );

    expect(find.text('It is your turn to receive'), findsOneWidget);
    expect(
      Directionality.of(
        tester.element(find.text('It is your turn to receive')),
      ),
      TextDirection.ltr,
    );
  });

  testWidgets('shows the loading state while notifications load', (
    tester,
  ) async {
    await _pump(
      tester,
      locale: const Locale('en'),
      repository: _FakeNotificationRepository(pending: true),
    );
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsWidgets);
  });
}
