import 'package:gamiya/core/errors/app_error.dart';
import 'package:gamiya/core/errors/app_error_mapper.dart';
import 'package:gamiya/features/home/domain/backend_status_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase implementation of [BackendStatusRepository].
class SupabaseBackendStatusRepository implements BackendStatusRepository {
  new(this._client);

  final SupabaseClient _client;

  @override
  Future<void> ping() async {
    try {
      final response = await _client.rpc<String>('ping');
      if (response != 'pong') {
        throw const ServerError(code: 'UNEXPECTED_PING_RESPONSE');
      }
    } catch (error) {
      throw mapException(error);
    }
  }
}
