import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gamiya/core/errors/app_error_mapper.dart';
import 'package:gamiya/core/supabase/supabase_client_provider.dart';
import 'package:gamiya/features/auth/data/supabase_auth_data_source.dart';
import 'package:gamiya/features/auth/data/supabase_auth_repository.dart';
import 'package:gamiya/features/auth/domain/auth_repository.dart';
import 'package:gamiya/features/auth/domain/auth_user.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => SupabaseAuthRepository(
    SupabaseAuthDataSource(ref.watch(supabaseClientProvider)),
  ),
);

final authControllerProvider =
    NotifierProvider<AuthController, AsyncValue<AuthUser?>>(AuthController.new);

/// Owns the current persisted auth session and authentication actions.
class AuthController extends Notifier<AsyncValue<AuthUser?>> {
  StreamSubscription<AuthUser?>? _subscription;

  @override
  AsyncValue<AuthUser?> build() {
    final repository = ref.watch(authRepositoryProvider);
    _subscription = repository.authChanges.listen(
      (user) => state = AsyncData(user),
      onError: (Object error, StackTrace stackTrace) {
        state = AsyncError(mapException(error), stackTrace);
      },
    );
    ref.onDispose(() => _subscription?.cancel());
    return AsyncData(repository.currentUser);
  }

  Future<void> signIn({required String email, required String password}) =>
      _run(
        () => ref
            .read(authRepositoryProvider)
            .signIn(email: email, password: password),
      );

  Future<void> signUp({
    required String email,
    required String password,
    required String displayName,
  }) => _run(
    () => ref
        .read(authRepositoryProvider)
        .signUp(email: email, password: password, displayName: displayName),
  );

  Future<void> signOut() => _run(
    () => ref.read(authRepositoryProvider).signOut(),
    signedOutOnSuccess: true,
  );

  Future<void> _run(
    Future<void> Function() action, {
    bool signedOutOnSuccess = false,
  }) async {
    state = const AsyncLoading();
    try {
      await action();
      if (signedOutOnSuccess) {
        state = const AsyncData(null);
      } else {
        state = AsyncData(ref.read(authRepositoryProvider).currentUser);
      }
    } on Object catch (error, stackTrace) {
      state = AsyncError(mapException(error), stackTrace);
    }
  }
}
