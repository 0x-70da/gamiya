import 'package:gamiya/features/profile/domain/user_profile.dart';

/// Reads and updates the current user's profile.
abstract interface class ProfileRepository {
  Future<UserProfile> getCurrentProfile();

  Future<UserProfile> updateCurrentProfile({
    required String displayName,
    required String? phone,
    required String locale,
  });
}
