import 'package:gamiya/core/errors/app_error_mapper.dart';
import 'package:gamiya/features/profile/data/supabase_profile_data_source.dart';
import 'package:gamiya/features/profile/domain/profile_repository.dart';
import 'package:gamiya/features/profile/domain/user_profile.dart';

/// Converts profile table responses into domain profiles.
class SupabaseProfileRepository implements ProfileRepository {
  const new(this._dataSource);

  final SupabaseProfileDataSource _dataSource;

  @override
  Future<UserProfile> getCurrentProfile() async {
    try {
      return UserProfile.fromJson(await _dataSource.getCurrentProfile());
    } on Object catch (error) {
      throw mapException(error);
    }
  }

  @override
  Future<UserProfile> updateCurrentProfile({
    required String displayName,
    required String? phone,
    required String locale,
  }) async {
    try {
      return UserProfile.fromJson(
        await _dataSource.updateCurrentProfile(
          displayName: displayName,
          phone: phone,
          locale: locale,
        ),
      );
    } on Object catch (error) {
      throw mapException(error);
    }
  }

  @override
  Future<Map<String, dynamic>> exportMyData() async {
    try {
      return await _dataSource.exportMyData();
    } on Object catch (error) {
      throw mapException(error);
    }
  }

  @override
  Future<void> deleteAccount() async {
    try {
      await _dataSource.deleteAccount();
    } on Object catch (error) {
      throw mapException(error);
    }
  }
}
