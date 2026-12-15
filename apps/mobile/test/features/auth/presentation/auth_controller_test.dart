import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gamiya/core/errors/app_error.dart';
import 'package:gamiya/features/auth/domain/auth_repository.dart';
import 'package:gamiya/features/auth/domain/auth_user.dart';
import 'package:gamiya/features/auth/presentation/auth_controller.dart';

final class _FakeAuthRepository({final Exception? failure})
    implements AuthRepository {
  final StreamController<AuthUser?> changes =
      StreamController<AuthUser?>.broadcast();
  AuthUser? user;
  String? signedUpName;

  @override
  AuthUser? get currentUser => user;

  @override
  Stream<AuthUser?> get authChanges => changes.stream;

  @override
  Future<void> signIn({required String email, required String password}) async {
    if (failure != null) {
      throw failure!;
    }
    user = const AuthUser(id: 'user-id', email: 'person@example.com');
    changes.add(user);
  }

  @override
  Future<void> signOut() async {
    user = null;
    changes.add(null);
  }

  @override
  Future<void> handleDeepLink(Uri uri) async {
    if (uri.queryParameters['code'] != 'good') {
      throw Exception('invalid code');
    }
    user = const AuthUser(id: 'user-id', email: 'person@example.com');
    changes.add(user);
  }

  @override
  Future<void> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    signedUpName = displayName;
    user = const AuthUser(id: 'user-id', email: 'person@example.com');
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

void main() {
  test('restores current user and signs out through the controller', () async {
    final repository = _FakeAuthRepository()
      ..user = const AuthUser(id: 'user-id');
    final container = ProviderContainer(
      overrides: [authRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    addTearDown(repository.changes.close);

    expect(container.read(authControllerProvider).value?.id, 'user-id');

    await container.read(authControllerProvider.notifier).signOut();

    expect(container.read(authControllerProvider).value, isNull);
  });

  test(
    'passes display name during registration and updates session state',
    () async {
      final repository = _FakeAuthRepository();
      final container = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      addTearDown(repository.changes.close);

      await container
          .read(authControllerProvider.notifier)
          .signUp(
            email: 'person@example.com',
            password: 'secure-password',
            displayName: 'New User',
          );

      expect(repository.signedUpName, 'New User');
      expect(container.read(authControllerProvider).value?.id, 'user-id');
    },
  );

  test('maps authentication failures to app errors', () async {
    final repository = _FakeAuthRepository(failure: const _AuthFailure());
    final container = ProviderContainer(
      overrides: [authRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    addTearDown(repository.changes.close);

    await container
        .read(authControllerProvider.notifier)
        .signIn(email: 'person@example.com', password: 'wrong-password');

    expect(
      container.read(authControllerProvider).asError?.error,
      isA<UnexpectedError>(),
    );
  });

  test('handleDeepLink reports established sessions only', () async {
    final repository = _FakeAuthRepository();
    final container = ProviderContainer(
      overrides: [authRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    container.listen(authControllerProvider, (_, _) {});

    expect(
      await container
          .read(authControllerProvider.notifier)
          .handleDeepLink(Uri.parse('com.gamiya.app://auth/confirm?code=bad')),
      isFalse,
    );
    expect(
      await container
          .read(authControllerProvider.notifier)
          .handleDeepLink(Uri.parse('com.gamiya.app://auth/confirm?code=good')),
      isTrue,
    );
  });
}

final class _AuthFailure implements Exception {
  const new();
}
