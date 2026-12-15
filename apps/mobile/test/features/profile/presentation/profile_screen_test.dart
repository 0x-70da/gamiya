import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gamiya/core/theme/theme_preference_provider.dart';
import 'package:gamiya/features/auth/domain/auth_repository.dart';
import 'package:gamiya/features/auth/domain/auth_user.dart';
import 'package:gamiya/features/auth/presentation/auth_controller.dart';
import 'package:gamiya/features/notifications/domain/notification_item.dart';
import 'package:gamiya/features/notifications/domain/notification_preferences.dart';
import 'package:gamiya/features/notifications/domain/notification_repository.dart';
import 'package:gamiya/features/notifications/presentation/notification_providers.dart';
import 'package:gamiya/features/profile/domain/profile_repository.dart';
import 'package:gamiya/features/profile/domain/user_profile.dart';
import 'package:gamiya/features/profile/presentation/privacy_screen.dart';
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

final class _FakeProfileRepository implements ProfileRepository {
  String? savedName;
  String? savedPhone;
  String? savedLocale;
  bool exported = false;
  bool deleted = false;

  @override
  Future<UserProfile> getCurrentProfile() async => const UserProfile(
    id: 'user-id',
    displayName: 'Existing Name',
    locale: 'ar',
  );

  @override
  Future<UserProfile> updateCurrentProfile({
    required String displayName,
    required String? phone,
    required String locale,
  }) async {
    savedName = displayName;
    savedPhone = phone;
    savedLocale = locale;
    return UserProfile(
      id: 'user-id',
      displayName: displayName,
      phone: phone,
      locale: locale,
    );
  }

  @override
  Future<Map<String, dynamic>> exportMyData() async {
    exported = true;
    return const {};
  }

  @override
  Future<void> deleteAccount() async {
    deleted = true;
  }
}

final class _FakeThemeRepository implements ThemePreferenceRepository {
  ThemeMode? savedMode;

  @override
  Future<ThemeMode> load() async => ThemeMode.system;

  @override
  Future<void> save(ThemeMode mode) async {
    savedMode = mode;
  }
}

void main() {
  testWidgets('renders the profile in Arabic RTL', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
          profileRepositoryProvider.overrideWithValue(_FakeProfileRepository()),
          themePreferenceRepositoryProvider.overrideWithValue(
            _FakeThemeRepository(),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ProfileScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ملفي الشخصي'), findsOneWidget);
    expect(find.text('الاسم الظاهر'), findsOneWidget);
    expect(find.text('رقم الهاتف'), findsOneWidget);
    expect(
      Directionality.of(
        tester.element(find.byKey(const Key('profile-display-name'))),
      ),
      TextDirection.rtl,
    );
  });

  testWidgets('phone is optional and overlong values prevent profile updates', (
    tester,
  ) async {
    final profileRepository = _FakeProfileRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
          profileRepositoryProvider.overrideWithValue(profileRepository),
          themePreferenceRepositoryProvider.overrideWithValue(
            _FakeThemeRepository(),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ProfileScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('profile-phone')), '1' * 33);
    await tester.ensureVisible(find.byKey(const Key('profile-save')));
    await tester.tap(find.byKey(const Key('profile-save')));
    await tester.pumpAndSettle();

    expect(find.text('Use 32 characters or fewer.'), findsOneWidget);
    expect(profileRepository.savedName, isNull);
  });

  testWidgets('edits profile fields, language, and local theme preference', (
    tester,
  ) async {
    final profileRepository = _FakeProfileRepository();
    final themeRepository = _FakeThemeRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
          profileRepositoryProvider.overrideWithValue(profileRepository),
          themePreferenceRepositoryProvider.overrideWithValue(themeRepository),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ProfileScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('profile-display-name')),
      'Updated Name',
    );
    await tester.enterText(find.byKey(const Key('profile-phone')), '123456789');
    await tester.tap(find.byKey(const Key('profile-language')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('profile-save')));
    await tester.tap(find.byKey(const Key('profile-save')));
    await tester.pumpAndSettle();

    expect(profileRepository.savedName, 'Updated Name');
    expect(profileRepository.savedPhone, '123456789');
    expect(profileRepository.savedLocale, 'en');
    expect(themeRepository.savedMode, ThemeMode.dark);
  });

  testWidgets('toggles notification reminders from the profile', (
    tester,
  ) async {
    final notifications = _FakeNotificationRepository();
    final profileRepository = _FakeProfileRepository();
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
          profileRepositoryProvider.overrideWithValue(profileRepository),
          themePreferenceRepositoryProvider.overrideWithValue(
            _FakeThemeRepository(),
          ),
          notificationRepositoryProvider.overrideWithValue(notifications),
        ],
        child: const MaterialApp(
          locale: Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ProfileScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const Key('notifications-reminders-toggle')),
    );
    await tester.tap(find.byKey(const Key('notifications-reminders-toggle')));
    await tester.pumpAndSettle();

    expect(notifications.savedRemindersEnabled, isFalse);

    await tester.ensureVisible(
      find.byKey(const Key('notifications-mute-toggle')),
    );
    await tester.tap(find.byKey(const Key('notifications-mute-toggle')));
    await tester.pumpAndSettle();

    expect(notifications.savedMutedUntil, isNotNull);
    expect(notifications.savedMutedUntil!.isAfter(DateTime.now()), isTrue);

    await tester.ensureVisible(find.byKey(const Key('profile-export-data')));
    await tester.tap(find.byKey(const Key('profile-export-data')));
    await tester.pumpAndSettle();
    expect(profileRepository.exported, isTrue);

    await tester.ensureVisible(find.byKey(const Key('profile-delete-account')));
    await tester.tap(find.byKey(const Key('profile-delete-account')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('delete-account-confirm')));
    await tester.pumpAndSettle();
    expect(profileRepository.deleted, isTrue);
  });

  testWidgets('privacy screen links to the hosted policy when configured', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: PrivacyScreen(policyUrl: 'https://example.com/privacy'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('privacy-open-url')), findsOneWidget);
  });
}

final class _FakeNotificationRepository implements NotificationRepository {
  bool? savedRemindersEnabled;
  DateTime? savedMutedUntil;

  @override
  Stream<List<NotificationItem>> watchMine() => const Stream.empty();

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
  }) async {
    savedRemindersEnabled = remindersEnabled;
    savedMutedUntil = mutedUntil;
  }
}
