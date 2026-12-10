import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gamiya/app.dart';
import 'package:gamiya/core/errors/app_error.dart';
import 'package:gamiya/core/theme/theme_preference_provider.dart';
import 'package:gamiya/features/auth/domain/auth_repository.dart';
import 'package:gamiya/features/auth/domain/auth_user.dart';
import 'package:gamiya/features/auth/presentation/auth_controller.dart';
import 'package:gamiya/features/gamiyas/domain/gamiya.dart';
import 'package:gamiya/features/gamiyas/domain/gamiya_repository.dart';
import 'package:gamiya/features/gamiyas/presentation/gamiya_providers.dart';
import 'package:gamiya/features/profile/domain/profile_repository.dart';
import 'package:gamiya/features/profile/domain/user_profile.dart';
import 'package:gamiya/features/profile/presentation/profile_controller.dart';
import 'package:material_ui/material_ui.dart';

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
  Future<void> signOut() async {}

  @override
  Future<void> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {}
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
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        gamiyaRepositoryProvider.overrideWithValue(repository),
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

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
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
}
