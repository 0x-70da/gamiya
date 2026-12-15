import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gamiya/core/errors/app_error.dart';
import 'package:gamiya/core/theme/theme_preference_provider.dart';
import 'package:gamiya/features/auth/domain/auth_repository.dart';
import 'package:gamiya/features/auth/domain/auth_user.dart';
import 'package:gamiya/features/auth/presentation/auth_controller.dart';
import 'package:gamiya/features/profile/domain/profile_repository.dart';
import 'package:gamiya/features/profile/domain/user_profile.dart';
import 'package:gamiya/features/profile/presentation/profile_controller.dart';
import 'package:gamiya/features/profile/presentation/profile_screen.dart';
import 'package:gamiya/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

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

class _PendingProfileRepository implements ProfileRepository {
  late Future<UserProfile> profile;
  @override
  Future<UserProfile> getCurrentProfile() => profile;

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

const List<({Locale locale, String networkError})> _locales = [
  (
    locale: Locale('ar'),
    networkError:
        'لا يوجد اتصال بالإنترنت. تحقق من الشبكة ثم '
        'أعد المحاولة.',
  ),
  (
    locale: Locale('en'),
    networkError: 'No internet connection. Check your network and try again.',
  ),
];

void main() {
  for (final config in _locales) {
    testWidgets('profile loading/error (${config.locale.languageCode})', (
      tester,
    ) async {
      final profile = Completer<UserProfile>();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
            profileRepositoryProvider.overrideWithValue(
              _PendingProfileRepository()..profile = profile.future,
            ),
            themePreferenceRepositoryProvider.overrideWithValue(
              _FakeThemeRepository(),
            ),
          ],
          child: MaterialApp(
            locale: config.locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const ProfileScreen(),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      profile.completeError(const NetworkError());
      await tester.pumpAndSettle();

      expect(find.text(config.networkError), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.text(config.networkError))),
        config.locale.languageCode == 'ar'
            ? TextDirection.rtl
            : TextDirection.ltr,
      );
    });
  }
}
