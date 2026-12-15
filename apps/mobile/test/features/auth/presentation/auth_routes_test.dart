import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gamiya/app.dart';
import 'package:gamiya/core/theme/theme_preference_provider.dart';
import 'package:gamiya/features/auth/domain/auth_repository.dart';
import 'package:gamiya/features/auth/domain/auth_user.dart';
import 'package:gamiya/features/auth/presentation/auth_controller.dart';
import 'package:gamiya/features/auth/presentation/login_screen.dart';
import 'package:gamiya/features/gamiyas/domain/gamiya.dart';
import 'package:gamiya/features/gamiyas/presentation/gamiya_providers.dart';
import 'package:gamiya/features/home/domain/backend_status_repository.dart';
import 'package:gamiya/features/home/presentation/backend_status_provider.dart';
import 'package:gamiya/features/profile/domain/profile_repository.dart';
import 'package:gamiya/features/profile/domain/user_profile.dart';
import 'package:gamiya/features/profile/presentation/profile_controller.dart';
import 'package:gamiya/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class _FakeAuthRepository implements AuthRepository {
  final changes = StreamController<AuthUser?>.broadcast();
  AuthUser? user;

  @override
  AuthUser? get currentUser => user;

  @override
  Stream<AuthUser?> get authChanges => changes.stream;

  @override
  Future<void> signIn({required String email, required String password}) async {
    user = AuthUser(id: 'user-id', email: email);
    changes.add(user);
  }

  @override
  Future<void> signOut() async {
    user = null;
    changes.add(null);
  }

  @override
  Future<void> handleDeepLink(Uri uri) async {}

  @override
  Future<void> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    user = AuthUser(id: 'user-id', email: email);
    changes.add(user);
  }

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

final class _FakeBackendStatusRepository implements BackendStatusRepository {
  @override
  Future<void> ping() async {}
}

final class _FakeThemeRepository implements ThemePreferenceRepository {
  @override
  Future<ThemeMode> load() async => ThemeMode.system;

  @override
  Future<void> save(ThemeMode mode) async {}
}

void main() {
  // Sign-out clears the last-known cache via SharedPreferences.
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('renders English login in LTR', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: LoginScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sign in'), findsNWidgets(2));
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byKey(const Key('login-email')))),
      TextDirection.ltr,
    );
  });

  testWidgets('guards routes through registration, sign out, and sign in', (
    tester,
  ) async {
    final authRepository = _FakeAuthRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepository),
          myGamiyasProvider.overrideWith((ref) async => <Gamiya>[]),
          profileRepositoryProvider.overrideWithValue(_FakeProfileRepository()),
          backendStatusRepositoryProvider.overrideWithValue(
            _FakeBackendStatusRepository(),
          ),
          themePreferenceRepositoryProvider.overrideWithValue(
            _FakeThemeRepository(),
          ),
        ],
        child: const GamiyaApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login-submit')), findsOneWidget);
    await tester.tap(find.text('إنشاء حساب جديد'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('register-name')), 'Test User');
    await tester.enterText(
      find.byKey(const Key('register-email')),
      'test@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('register-password')),
      'secure-password',
    );
    await tester.enterText(
      find.byKey(const Key('register-confirm-password')),
      'secure-password',
    );
    await tester.ensureVisible(find.byKey(const Key('register-submit')));
    await tester.tap(find.byKey(const Key('register-submit')));
    await tester.pumpAndSettle();

    expect(find.text('ابدأ جمعية ادخار جديدة'), findsOneWidget);
    await tester.tap(find.byTooltip('تسجيل الخروج'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login-submit')), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('login-email')),
      'test@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('login-password')),
      'secure-password',
    );
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    expect(find.text('ابدأ جمعية ادخار جديدة'), findsOneWidget);
    await authRepository.changes.close();
  });
}
