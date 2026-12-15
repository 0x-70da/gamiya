import 'package:gamiya/features/auth/domain/auth_user.dart';

/// Auth operations required by the app.
abstract interface class AuthRepository {
  AuthUser? get currentUser;

  Stream<AuthUser?> get authChanges;

  Future<void> signIn({required String email, required String password});

  Future<void> signUp({
    required String email,
    required String password,
    required String displayName,
  });

  Future<void> signOut();

  /// Sends a password-reset email that deep-links back into the app.
  Future<void> resetPassword(String email);

  /// Sets a new password for the signed-in (recovery) session.
  Future<void> updatePassword(String password) async {}

  /// Emits true when a password-recovery deep link established a session.
  Stream<bool> get passwordRecoveryChanges async* {
    yield false;
  }

  /// Exchanges an email-confirmation deep link for a session.
  ///
  /// Default no-op for test fakes; the Supabase implementation overrides it.
  Future<void> handleDeepLink(Uri uri) async {}
}
