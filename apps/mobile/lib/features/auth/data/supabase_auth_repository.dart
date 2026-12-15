import 'package:gamiya/core/errors/app_error_mapper.dart';
import 'package:gamiya/features/auth/data/supabase_auth_data_source.dart';
import 'package:gamiya/features/auth/domain/auth_repository.dart';
import 'package:gamiya/features/auth/domain/auth_user.dart';

/// Maps Supabase Auth records to the app's auth domain.
class SupabaseAuthRepository implements AuthRepository {
  const new(this._dataSource);

  final SupabaseAuthDataSource _dataSource;

  @override
  AuthUser? get currentUser => _mapUser(_dataSource.currentUser);

  @override
  Stream<AuthUser?> get authChanges => _dataSource.authChanges.map(_mapUser);

  @override
  Future<void> signIn({required String email, required String password}) =>
      _dataSource.signIn(email: email.trim(), password: password);

  @override
  Future<void> signUp({
    required String email,
    required String password,
    required String displayName,
  }) => _dataSource.signUp(
    email: email.trim(),
    password: password,
    displayName: displayName,
  );

  @override
  Future<void> signOut() => _dataSource.signOut();

  @override
  Future<void> resetPassword(String email) async {
    try {
      await _dataSource.resetPassword(email);
    } on Object catch (error) {
      throw mapException(error);
    }
  }

  @override
  Stream<bool> get passwordRecoveryChanges =>
      _dataSource.passwordRecoveryChanges;

  @override
  Future<void> updatePassword(String password) async {
    try {
      await _dataSource.updatePassword(password);
    } on Object catch (error) {
      throw mapException(error);
    }
  }

  @override
  Future<void> handleDeepLink(Uri uri) async {
    try {
      await _dataSource.handleDeepLink(uri);
    } on Object catch (error) {
      throw mapException(error);
    }
  }

  static AuthUser? _mapUser(AuthUser? user) => user;
}
