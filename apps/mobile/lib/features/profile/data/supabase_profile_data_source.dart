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

  /// Exports the signed-in user's personal data via `my_data_export()`.
  Future<Map<String, dynamic>> exportMyData() async {
    _requireUserId();
    final result = await _client.rpc<Map<String, dynamic>>('my_data_export');
    return result;
  }

  /// Deletes the account via the `delete-account` Edge Function.
  Future<void> deleteAccount() async {
    _requireUserId();
    await _client.functions.invoke('delete-account');
  }

  String _requireUserId() {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw const AuthException('User is not authenticated');
    }
    return userId;
  }
}
