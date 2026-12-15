import 'package:gamiya/core/config/auth_redirect.dart';
import 'package:gamiya/features/auth/domain/auth_user.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthChangeEvent, SupabaseClient, User, UserAttributes;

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
      emailRedirectTo: authRedirectUrl,
      data: {'display_name': displayName.trim()},
    );
  }

  /// Exchanges the email-confirmation deep link for a persisted session.
  Future<void> handleDeepLink(Uri uri) async {
    await _client.auth.getSessionFromUrl(uri);
  }

  Future<void> signOut() => _client.auth.signOut();

  Future<void> resetPassword(String email) => _client.auth
      .resetPasswordForEmail(email.trim(), redirectTo: authRedirectUrl);

  Stream<bool> get passwordRecoveryChanges => _client.auth.onAuthStateChange
      .map((change) => change.event == AuthChangeEvent.passwordRecovery)
      .distinct();

  Future<void> updatePassword(String password) =>
      _client.auth.updateUser(UserAttributes(password: password));

  static AuthUser? _mapUser(User? user) =>
      user == null ? null : AuthUser(id: user.id, email: user.email);
}
