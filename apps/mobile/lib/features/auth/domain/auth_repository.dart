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
}
