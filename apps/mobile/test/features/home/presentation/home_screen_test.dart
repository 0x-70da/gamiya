import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gamiya/app.dart';
import 'package:gamiya/core/errors/app_error.dart';
import 'package:gamiya/core/theme/theme_preference_provider.dart';
import 'package:gamiya/features/auth/domain/auth_repository.dart';
import 'package:gamiya/features/auth/domain/auth_user.dart';
import 'package:gamiya/features/auth/presentation/auth_controller.dart';
import 'package:gamiya/features/home/domain/backend_status_repository.dart';
import 'package:gamiya/features/home/presentation/backend_status_provider.dart';
import 'package:gamiya/features/profile/domain/profile_repository.dart';
import 'package:gamiya/features/profile/domain/user_profile.dart';
import 'package:gamiya/features/profile/presentation/profile_controller.dart';
import 'package:material_ui/material_ui.dart';

final class _FakeBackendStatusRepository implements BackendStatusRepository {
  new({this.error, this.pending = false});

  final AppError? error;
  final bool pending;

  @override
  Future<void> ping() async {
    if (pending) {
      // Never completes: used to assert the loading state.
      await Completer<void>().future;
    }
    if (error != null) {
      throw error!;
    }
  }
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
  required BackendStatusRepository repository,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        backendStatusRepositoryProvider.overrideWithValue(repository),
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
  testWidgets('renders Arabic home in RTL with a connected backend', (
    tester,
  ) async {
    await _pumpHome(
      tester,
      locale: const Locale('ar'),
      repository: _FakeBackendStatusRepository(),
    );
    await tester.pumpAndSettle();

    expect(find.text('جمعية'), findsOneWidget);
    expect(find.text('أهلاً بك في جمعية'), findsOneWidget);
    expect(find.text('متصل بالخادم'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('جمعية'))),
      TextDirection.rtl,
    );
  });

  testWidgets('renders English home in LTR', (tester) async {
    await _pumpHome(
      tester,
      locale: const Locale('en'),
      repository: _FakeBackendStatusRepository(),
    );
    await tester.pumpAndSettle();

    expect(find.text('Gamiya'), findsWidgets);
    expect(find.text('Connected to the backend'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('Gamiya').first)),
      TextDirection.ltr,
    );
  });

  testWidgets('shows the loading state while the ping is in flight', (
    tester,
  ) async {
    await _pumpHome(
      tester,
      locale: const Locale('ar'),
      repository: _FakeBackendStatusRepository(pending: true),
    );
    await tester.pump();

    expect(find.text('جارٍ التحقق من الاتصال…'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('shows the English loading state', (tester) async {
    await _pumpHome(
      tester,
      locale: const Locale('en'),
      repository: _FakeBackendStatusRepository(pending: true),
    );
    await tester.pump();

    expect(find.text('Checking connection…'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('shows the English error and a retry action', (tester) async {
    await _pumpHome(
      tester,
      locale: const Locale('en'),
      repository: _FakeBackendStatusRepository(error: const ServerError()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not reach the backend'), findsOneWidget);
    expect(
      find.text('Something went wrong on our side. Please try again.'),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('shows a localized error and a retry action', (tester) async {
    await _pumpHome(
      tester,
      locale: const Locale('ar'),
      repository: _FakeBackendStatusRepository(error: const NetworkError()),
    );
    await tester.pumpAndSettle();

    expect(find.text('تعذّر الوصول إلى الخادم'), findsOneWidget);
    expect(
      find.text('لا يوجد اتصال بالإنترنت. تحقق من الشبكة ثم أعد المحاولة.'),
      findsOneWidget,
    );
    expect(find.text('إعادة المحاولة'), findsOneWidget);
  });
}
