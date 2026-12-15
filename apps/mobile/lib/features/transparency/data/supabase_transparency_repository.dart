import 'package:gamiya/core/errors/app_error_mapper.dart';
import 'package:gamiya/features/transparency/domain/activity_feed_item.dart';
import 'package:gamiya/features/transparency/domain/ledger_row.dart';
import 'package:gamiya/features/transparency/domain/member_statement_row.dart';
import 'package:gamiya/features/transparency/domain/transparency_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase implementation of [TransparencyRepository].
class SupabaseTransparencyRepository implements TransparencyRepository {
  const new(this._client);

  final SupabaseClient _client;

  @override
  Future<List<ActivityFeedItem>> fetchFeedPage(
    String gamiyaId, {
    DateTime? cursorCreatedAt,
    String? cursorId,
    int limit = 30,
  }) async {
    try {
      final rows = await _client.rpc<List<dynamic>>(
        'activity_feed',
        params: {
          'p_gamiya_id': gamiyaId,
          'p_before_created_at': cursorCreatedAt?.toUtc().toIso8601String(),
          'p_before_id': cursorId,
          'p_limit': limit,
        },
      );
      return [
        for (final row in rows)
          ActivityFeedItem.fromJson(Map<String, dynamic>.from(row as Map)),
      ];
    } on Object catch (error) {
      throw mapException(error);
    }
  }

  @override
  Future<List<MemberStatementRow>> statement(String gamiyaId) async {
    try {
      final rows = await _client.rpc<List<dynamic>>(
        'member_statement',
        params: {'p_gamiya_id': gamiyaId},
      );
      return [
        for (final row in rows)
          MemberStatementRow.fromJson(Map<String, dynamic>.from(row as Map)),
      ];
    } on Object catch (error) {
      throw mapException(error);
    }
  }

  @override
  Future<List<LedgerRow>> ledgerExport(String gamiyaId) async {
    try {
      final rows = await _client.rpc<List<dynamic>>(
        'ledger_export',
        params: {'p_gamiya_id': gamiyaId},
      );
      return [
        for (final row in rows)
          LedgerRow.fromJson(Map<String, dynamic>.from(row as Map)),
      ];
    } on Object catch (error) {
      throw mapException(error);
    }
  }
}
