import 'package:flutter_test/flutter_test.dart';
import 'package:gamiya/core/errors/app_error.dart';
import 'package:gamiya/features/profile/data/supabase_profile_data_source.dart';
import 'package:gamiya/features/profile/data/supabase_profile_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final class _FailingProfileDataSource implements SupabaseProfileDataSource {
  @override
  Future<Map<String, dynamic>> getCurrentProfile() async =>
      throw const AuthException('Not authenticated');

  @override
  Future<Map<String, dynamic>> updateCurrentProfile({
    required String displayName,
    required String? phone,
    required String locale,
  }) async => throw const AuthException('Not authenticated');

  @override
  Future<Map<String, dynamic>> exportMyData() async =>
      throw const AuthException('Not authenticated');

  @override
  Future<void> deleteAccount() async =>
      throw const AuthException('Not authenticated');
}

void main() {
  test('maps profile loading authentication failures to app errors', () async {
    final repository = SupabaseProfileRepository(_FailingProfileDataSource());

    await expectLater(
      repository.getCurrentProfile(),
      throwsA(isA<AuthError>()),
    );
  });
}
