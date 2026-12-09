import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase table operations for the current user's own profile.
class SupabaseProfileDataSource {
  const new(this._client);

  final SupabaseClient _client;

  Future<Map<String, dynamic>> getCurrentProfile() async {
    final userId = _requireUserId();
    return await _client
        .from('profiles')
        .select('id, display_name, phone, locale')
        .eq('id', userId)
        .single();
  }

  Future<Map<String, dynamic>> updateCurrentProfile({
    required String displayName,
    required String? phone,
    required String locale,
  }) async {
    final userId = _requireUserId();
    return await _client
        .from('profiles')
        .update({
          'display_name': displayName.trim(),
          'phone': phone?.trim().isEmpty ?? true ? null : phone!.trim(),
          'locale': locale,
        })
        .eq('id', userId)
        .select('id, display_name, phone, locale')
        .single();
  }

  String _requireUserId() {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw const AuthException('User is not authenticated');
    }
    return userId;
  }
}
