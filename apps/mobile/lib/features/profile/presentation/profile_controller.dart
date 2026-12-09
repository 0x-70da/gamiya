import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gamiya/core/errors/app_error.dart';
import 'package:gamiya/core/errors/app_error_mapper.dart';
import 'package:gamiya/core/supabase/supabase_client_provider.dart';
import 'package:gamiya/features/auth/presentation/auth_controller.dart';
import 'package:gamiya/features/profile/data/supabase_profile_data_source.dart';
import 'package:gamiya/features/profile/data/supabase_profile_repository.dart';
import 'package:gamiya/features/profile/domain/profile_repository.dart';
import 'package:gamiya/features/profile/domain/user_profile.dart';

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => SupabaseProfileRepository(
    SupabaseProfileDataSource(ref.watch(supabaseClientProvider)),
  ),
);

final profileControllerProvider =
    AsyncNotifierProvider<ProfileController, UserProfile>(
      ProfileController.new,
    );

final profileMutationProvider =
    NotifierProvider<ProfileMutationController, ProfileMutationState>(
      ProfileMutationController.new,
    );

class const ProfileMutationState({
  final bool isSaving = false,
  final AppError? error,
});

class ProfileMutationController extends Notifier<ProfileMutationState> {
  @override
  ProfileMutationState build() => const ProfileMutationState();

  void begin() => state = const ProfileMutationState(isSaving: true);

  void complete() => state = const ProfileMutationState();

  void fail(AppError error) => state = ProfileMutationState(error: error);
}

/// Loads and updates the authenticated user's profile.
class ProfileController extends AsyncNotifier<UserProfile> {
  @override
  Future<UserProfile> build() {
    if (ref.watch(authControllerProvider).value == null &&
        ref.read(authRepositoryProvider).currentUser == null) {
      throw const AuthError();
    }
    return ref.watch(profileRepositoryProvider).getCurrentProfile();
  }

  Future<void> save({
    required String displayName,
    required String? phone,
    required String locale,
  }) async {
    final mutation = ref.read(profileMutationProvider.notifier)..begin();
    try {
      state = AsyncData(
        await ref
            .read(profileRepositoryProvider)
            .updateCurrentProfile(
              displayName: displayName,
              phone: phone,
              locale: locale,
            ),
      );
      mutation.complete();
    } on Object catch (error) {
      mutation.fail(mapException(error));
    }
  }
}
