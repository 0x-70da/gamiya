import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gamiya/core/errors/app_error.dart';
import 'package:gamiya/features/auth/domain/auth_repository.dart';
import 'package:gamiya/features/auth/domain/auth_user.dart';
import 'package:gamiya/features/auth/presentation/auth_controller.dart';
import 'package:gamiya/features/profile/domain/profile_repository.dart';
import 'package:gamiya/features/profile/domain/user_profile.dart';
import 'package:gamiya/features/profile/presentation/profile_controller.dart';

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

final class _FakeProfileRepository({final Exception? failure})
    implements ProfileRepository {
  String? savedName;
  String? savedPhone;
  String? savedLocale;

  @override
  Future<UserProfile> getCurrentProfile() async => const UserProfile(
    id: 'user-id',
    displayName: 'Initial Name',
    locale: 'ar',
  );

  @override
  Future<UserProfile> updateCurrentProfile({
    required String displayName,
    required String? phone,
    required String locale,
  }) async {
    if (failure != null) {
      throw failure!;
    }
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
  Future<Map<String, dynamic>> exportMyData() async => const {};

  @override
  Future<void> deleteAccount() async {}
}

void main() {
  test('loads and saves editable profile fields', () async {
    final repository = _FakeProfileRepository();
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
        profileRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);

    await container.read(profileControllerProvider.future);
    await container
        .read(profileControllerProvider.notifier)
        .save(displayName: 'Updated Name', phone: '123456789', locale: 'en');

    expect(repository.savedName, 'Updated Name');
    expect(repository.savedPhone, '123456789');
    expect(repository.savedLocale, 'en');
    expect(container.read(profileControllerProvider).value?.locale, 'en');
  });

  test('maps profile update failures to app errors', () async {
    final repository = _FakeProfileRepository(failure: const _ProfileFailure());
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
        profileRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);

    await container.read(profileControllerProvider.future);
    await container
        .read(profileControllerProvider.notifier)
        .save(displayName: 'Updated Name', phone: null, locale: 'ar');

    expect(
      container.read(profileControllerProvider).value?.displayName,
      'Initial Name',
    );
    expect(
      container.read(profileMutationProvider).error,
      isA<UnexpectedError>(),
    );
  });
}

final class _ProfileFailure implements Exception {
  const new();
}
