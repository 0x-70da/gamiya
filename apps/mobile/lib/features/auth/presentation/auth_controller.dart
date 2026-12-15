import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gamiya/core/analytics/analytics_providers.dart';
import 'package:gamiya/core/cache/last_known_cache.dart';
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

/// True after a password-recovery deep link establishes a session (the
/// set-new-password screen keys off this).
final passwordRecoveryProvider = StreamProvider<bool>(
  (ref) => ref.watch(authRepositoryProvider).passwordRecoveryChanges,
);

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
        onSuccess: () =>
            ref.read(analyticsTrackerProvider).recordEvent('sign_in'),
      );

  Future<void> signUp({
    required String email,
    required String password,
    required String displayName,
  }) => _run(
    () => ref
        .read(authRepositoryProvider)
        .signUp(email: email, password: password, displayName: displayName),
    onSuccess: () => ref.read(analyticsTrackerProvider).recordEvent('sign_up'),
  );

  /// Handles an email-confirmation deep link. Returns true when a session
  /// was established; the auth stream then drives router redirects.
  Future<bool> handleDeepLink(Uri uri) async {
    try {
      await ref.read(authRepositoryProvider).handleDeepLink(uri);
    } on Object {
      // Fall through: a concurrent/earlier exchange may have succeeded.
    }
    return ref.read(authRepositoryProvider).currentUser != null;
  }

  /// Sets a new password on the recovery session. Errors are rethrown as
  /// typed app errors so the reset screen can surface them without losing
  /// the signed-in state.
  Future<void> updatePassword(String password) async {
    try {
      await ref.read(authRepositoryProvider).updatePassword(password);
    } on Object catch (error) {
      throw mapException(error);
    }
    state = AsyncData(ref.read(authRepositoryProvider).currentUser);
  }

  Future<void> signOut() => _run(() async {
    // Drop last-known cached rows so the next account never sees them.
    try {
      await const LastKnownCache().clear();
    } on Object {
      // Cache cleanup is best effort.
    }
    await ref.read(authRepositoryProvider).signOut();
  }, signedOutOnSuccess: true);

  Future<void> _run(
    Future<void> Function() action, {
    bool signedOutOnSuccess = false,
    void Function()? onSuccess,
  }) async {
    state = const AsyncLoading();
    try {
      await action();
      onSuccess?.call();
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
