import 'package:gamiya/features/profile/domain/user_profile.dart';

/// Reads and updates the current user's profile.
abstract interface class ProfileRepository {
  Future<UserProfile> getCurrentProfile();

  Future<UserProfile> updateCurrentProfile({
    required String displayName,
    required String? phone,
    required String locale,
  });

  /// Exports the signed-in user's personal data as a JSON map.
  Future<Map<String, dynamic>> exportMyData();

  /// Deletes the account via the `delete-account` Edge Function.
  ///
  /// Throws a validation error with code `ACCOUNT_HAS_ACTIVE_GAMIYA`
  /// when the user still organizes an active gamiya.
  Future<void> deleteAccount();
}
