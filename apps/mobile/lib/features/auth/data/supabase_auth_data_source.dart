import 'package:gamiya/features/auth/domain/auth_user.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show SupabaseClient, User;

/// Supabase Auth boundary. SDK types are kept inside the data layer.
class SupabaseAuthDataSource {
  const new(this._client);

  final SupabaseClient _client;

  AuthUser? get currentUser => _mapUser(_client.auth.currentUser);

  Stream<AuthUser?> get authChanges => _client.auth.onAuthStateChange
      .map((change) => _mapUser(change.session?.user))
      .distinct((previous, next) => previous?.id == next?.id);

  Future<void> signIn({required String email, required String password}) async {
    await _client.auth.signInWithPassword(email: email, password: password);
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    await _client.auth.signUp(
      email: email,
      password: password,
      data: {'display_name': displayName.trim()},
    );
  }

  Future<void> signOut() => _client.auth.signOut();

  static AuthUser? _mapUser(User? user) =>
      user == null ? null : AuthUser(id: user.id, email: user.email);
}
