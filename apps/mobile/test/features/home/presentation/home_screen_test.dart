import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gamiya/app.dart';
import 'package:gamiya/core/errors/app_error.dart';
import 'package:gamiya/core/theme/theme_preference_provider.dart';
import 'package:gamiya/features/auth/domain/auth_repository.dart';
import 'package:gamiya/features/auth/domain/auth_user.dart';
import 'package:gamiya/features/auth/presentation/auth_controller.dart';
import 'package:gamiya/features/contributions/domain/contribution.dart';
import 'package:gamiya/features/contributions/domain/contribution_repository.dart';
import 'package:gamiya/features/contributions/presentation/contribution_providers.dart';
import 'package:gamiya/features/gamiyas/domain/gamiya.dart';
import 'package:gamiya/features/gamiyas/domain/gamiya_repository.dart';
import 'package:gamiya/features/gamiyas/presentation/gamiya_providers.dart';
import 'package:gamiya/features/notifications/data/firebase_messaging_gateway.dart';
import 'package:gamiya/features/notifications/domain/local_notification_presenter.dart';
import 'package:gamiya/features/notifications/domain/notification_item.dart';
import 'package:gamiya/features/notifications/domain/notification_preferences.dart';
import 'package:gamiya/features/notifications/domain/notification_repository.dart';
import 'package:gamiya/features/notifications/presentation/messaging_coordinator.dart';
import 'package:gamiya/features/notifications/presentation/notification_providers.dart';
import 'package:gamiya/features/profile/domain/profile_repository.dart';
import 'package:gamiya/features/profile/domain/user_profile.dart';
import 'package:gamiya/features/profile/presentation/profile_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class _FakeGamiyaRepository implements GamiyaRepository {
  new({this.gamiyas = const [], this.error, this.pending = false});

  final List<Gamiya> gamiyas;
  final AppError? error;
  final bool pending;

  @override
  Future<List<Gamiya>> listMyGamiyas() async {
    if (pending) await Completer<void>().future;
    if (error != null) throw error!;
    return gamiyas;
  }

  @override
  Future<Gamiya> getGamiya(String gamiyaId) async => _testGamiya;

  @override
  Stream<List<GamiyaMember>> watchMembers(String gamiyaId) =>
      Stream.value(const []);

  @override
  Future<List<GamiyaRound>> getSchedule(String gamiyaId) async => const [];

  @override
  Stream<List<GamiyaRound>> watchSchedule(String gamiyaId) =>
      Stream.value(const []);

  @override
  Future<String> createGamiya(GamiyaDraftInput input) async => 'group-id';

  @override
  Future<String> createInvite(String gamiyaId) async => 'AB12CD34';

  @override
  Future<String> joinGamiya(String code) async => 'group-id';

  @override
  Future<void> leaveGamiya(String gamiyaId) async {}

  @override
  Future<void> removeMember(String gamiyaId, String userId) async {}

  @override
  Future<void> cancelGamiya(String gamiyaId) async {}

  @override
  Future<void> reorderPayout(String gamiyaId, List<String> userIds) async {}

  @override
  Future<void> startGamiya(String gamiyaId) async {}
}

final _testGamiya = Gamiya(
  id: 'group-id',
  name: 'Test group',
  organizerId: 'user-id',
  contributionAmount: 12550,
  frequency: 'monthly',
  startDate: DateTime(2027, 1, 15),
  payoutOrderMode: 'manual',
  maxMembers: 3,
  status: 'draft',
);

final _signOutEvents = <String>[];

final class _FakeNotificationRepository implements NotificationRepository {
  new({this.items = const []});
  final List<NotificationItem> items;

  @override
  Stream<List<NotificationItem>> watchMine() => Stream.value(items);

  @override
  Future<void> registerToken({
    required String token,
    required String platform,
    String? locale,
  }) async {}

  @override
  Future<void> unregisterToken(String token) async {}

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

final class _NoopPresenter implements LocalNotificationPresenter {
  @override
  Future<void> initialize(void Function(String? payload) onTap) async {}

  @override
  Future<void> present({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {}
}

final class _RecordingCoordinator extends MessagingCoordinator {
  new()
    : super(
        gateway: UnavailableMessagingGateway(),
        repository: _FakeNotificationRepository(),
        presenter: _NoopPresenter(),
      );

  bool _unregistered = false;

  @override
  Future<void> handleSignOut() async {
    if (_unregistered) return;
    _unregistered = true;
    _signOutEvents.add('unregister');
  }
}

final class _FakeContributionRepository implements ContributionRepository {
  new({this.dues = const []});
  final List<Contribution> dues;

  @override
  Stream<List<Contribution>> watchRound(String roundId) =>
      Stream.value(const []);

  @override
  Future<List<Contribution>> myDues() async => dues;

  @override
  Future<void> claim(String contributionId) async {}

  @override
  Future<void> confirm(String contributionId) async {}

  @override
  Future<void> reject(String contributionId, String reason) async {}
}

final class _FakeAuthRepository implements AuthRepository {
  @override
  AuthUser? get currentUser => const AuthUser(id: 'user-id');

  @override
  Stream<AuthUser?> get authChanges => const Stream.empty();

  @override
  Future<void> signIn({
    required String email,
    required String password,
  }) async {}

  @override
  Future<void> signOut() async {
    _signOutEvents.add('auth');
  }

  @override
  Future<void> handleDeepLink(Uri uri) async {}

  @override
  Future<void> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {}

  @override
  Future<void> resetPassword(String email) async {}

  @override
  Stream<bool> get passwordRecoveryChanges async* {
    yield false;
  }

  @override
  Future<void> updatePassword(String password) async {}
}

final class _FakeProfileRepository implements ProfileRepository {
  const new();

  @override
  Future<UserProfile> getCurrentProfile() async =>
      const UserProfile(id: 'user-id', displayName: 'Test User', locale: 'ar');

  @override
  Future<UserProfile> updateCurrentProfile({
    required String displayName,
    required String? phone,
    required String locale,
  }) async => UserProfile(
    id: 'user-id',
    displayName: displayName,
    phone: phone,
    locale: locale,
  );

  @override
  Future<Map<String, dynamic>> exportMyData() async => const {};

  @override
  Future<void> deleteAccount() async {}
}

final class _FakeThemeRepository implements ThemePreferenceRepository {
  @override
  Future<ThemeMode> load() async => ThemeMode.system;

  @override
  Future<void> save(ThemeMode mode) async {}
}

Future<void> _pumpHome(
  WidgetTester tester, {
  required Locale locale,
  required _FakeGamiyaRepository repository,
  List<Contribution> dues = const [],
  List<NotificationItem> notifications = const [],
  MessagingCoordinator? coordinator,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        gamiyaRepositoryProvider.overrideWithValue(repository),
        if (coordinator != null)
          messagingCoordinatorProvider.overrideWithValue(coordinator),
        notificationRepositoryProvider.overrideWithValue(
          _FakeNotificationRepository(items: notifications),
        ),
        contributionRepositoryProvider.overrideWithValue(
          _FakeContributionRepository(dues: dues),
        ),
        authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
        profileRepositoryProvider.overrideWithValue(
          const _FakeProfileRepository(),
        ),
        themePreferenceRepositoryProvider.overrideWithValue(
          _FakeThemeRepository(),
        ),
      ],
      child: GamiyaApp(locale: locale),
    ),
  );
}

void main() {
  // Sign-out clears the last-known cache via SharedPreferences.
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('renders the Arabic empty state in RTL', (tester) async {
    await _pumpHome(
      tester,
      locale: const Locale('ar'),
      repository: _FakeGamiyaRepository(),
    );
    await tester.pumpAndSettle();

    expect(find.text('جمعياتي'), findsOneWidget);
    expect(find.text('ابدأ جمعية ادخار جديدة'), findsOneWidget);
    expect(find.text('أنشئ جمعية وادعُ أعضاءك للانضمام.'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('ابدأ جمعية ادخار جديدة'))),
      TextDirection.rtl,
    );
  });

  testWidgets('renders the English empty state in LTR', (tester) async {
    await _pumpHome(
      tester,
      locale: const Locale('en'),
      repository: _FakeGamiyaRepository(),
    );
    await tester.pumpAndSettle();

    expect(find.text('My gamiyas'), findsOneWidget);
    expect(find.text('Start a savings group'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('Start a savings group'))),
      TextDirection.ltr,
    );
  });

  testWidgets('lists a joined group with a localized currency amount', (
    tester,
  ) async {
    await _pumpHome(
      tester,
      locale: const Locale('en'),
      repository: _FakeGamiyaRepository(gamiyas: [_testGamiya]),
    );
    await tester.pumpAndSettle();

    expect(find.text('Test group'), findsOneWidget);
    expect(find.textContaining('EGP 125.50'), findsOneWidget);
    expect(find.text('Draft'), findsOneWidget);
  });

  testWidgets('shows a loading state while the group list loads', (
    tester,
  ) async {
    await _pumpHome(
      tester,
      locale: const Locale('ar'),
      repository: _FakeGamiyaRepository(pending: true),
    );
    await tester.pump();

    expect(find.byType(Card), findsWidgets);
  });

  testWidgets('shows a localized error and retry action', (tester) async {
    await _pumpHome(
      tester,
      locale: const Locale('en'),
      repository: _FakeGamiyaRepository(error: const NetworkError()),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('No internet connection. Check your network and try again.'),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('shows outstanding dues with overdue styling', (tester) async {
    await _pumpHome(
      tester,
      locale: const Locale('ar'),
      repository: _FakeGamiyaRepository(gamiyas: [_testGamiya]),
      dues: [
        Contribution(
          id: 'due-1',
          gamiyaId: _testGamiya.id,
          roundId: 'round-1',
          userId: 'user-id',
          amount: 12550,
          status: 'pending',
          dueDate: DateTime(2026, 12),
          memberName: null,
          gamiyaName: 'Test group',
          roundNumber: 1,
          overdue: true,
        ),
      ],
    );
    await tester.pumpAndSettle();

    expect(find.text('مستحقاتي'), findsOneWidget);
    expect(find.byKey(const Key('my-due-due-1')), findsOneWidget);
    expect(find.text('متأخرة'), findsOneWidget);
  });

  testWidgets('shows the unread notifications badge', (tester) async {
    NotificationItem item(String id) => NotificationItem(
      id: id,
      type: 'payment_confirmed',
      gamiyaId: _testGamiya.id,
      createdAt: DateTime(2026, 12, 11),
    );
    await _pumpHome(
      tester,
      locale: const Locale('ar'),
      repository: _FakeGamiyaRepository(gamiyas: [_testGamiya]),
      notifications: [item('n1'), item('n2')],
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('home-notifications')), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('unregisters the device token before signing out', (
    tester,
  ) async {
    _signOutEvents.clear();
    await _pumpHome(
      tester,
      locale: const Locale('ar'),
      repository: _FakeGamiyaRepository(gamiyas: [_testGamiya]),
      coordinator: _RecordingCoordinator(),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('home-sign-out')));
    await tester.pumpAndSettle();

    expect(_signOutEvents, ['unregister', 'auth']);
  });

  testWidgets('opens the round ledger from a notification tile', (
    tester,
  ) async {
    await _pumpHome(
      tester,
      locale: const Locale('ar'),
      repository: _FakeGamiyaRepository(gamiyas: [_testGamiya]),
      notifications: [
        NotificationItem(
          id: 'n-nav',
          type: 'payment_claimed',
          gamiyaId: _testGamiya.id,
          roundId: 'round-1',
          createdAt: DateTime(2026, 12, 11),
        ),
      ],
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('home-notifications')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('notification-n-nav')));
    await tester.pumpAndSettle();

    expect(find.text('مساهمات الجولة'), findsOneWidget);
  });
}
