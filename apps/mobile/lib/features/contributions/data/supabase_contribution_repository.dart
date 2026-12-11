import 'package:gamiya/core/errors/app_error_mapper.dart';
import 'package:gamiya/features/contributions/domain/contribution.dart';
import 'package:gamiya/features/contributions/domain/contribution_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase data source and repository for contribution state.
class SupabaseContributionRepository implements ContributionRepository {
  const new(this._client);

  final SupabaseClient _client;

  @override
  Stream<List<Contribution>> watchRound(String roundId) => _client
      .from('contributions')
      .stream(primaryKey: ['id'])
      .eq('round_id', roundId)
      .asyncMap((rows) async {
        try {
          return await _attachPeople(rows);
        } on Object catch (error) {
          throw mapException(error);
        }
      });

  @override
  Future<List<Contribution>> myDues() async {
    try {
      final rows = await _client.rpc<List<dynamic>>('my_dues');
      return [
        for (final row in rows)
          Contribution.fromJson(Map<String, dynamic>.from(row as Map)),
      ];
    } on Object catch (error) {
      throw mapException(error);
    }
  }

  Future<List<Contribution>> _attachPeople(
    List<Map<String, dynamic>> rows,
  ) async {
    if (rows.isEmpty) return [];
    final userIds = rows.map((row) => row['user_id'] as String).toSet();
    final profiles = await _client
        .from('profiles')
        .select('id, display_name')
        .inFilter('id', userIds.toList());
    final names = {
      for (final profile in profiles)
        profile['id'] as String: profile['display_name'] as String,
    };
    final roundIds = rows.map((row) => row['round_id'] as String).toSet();
    final rounds = await _client
        .from('rounds')
        .select('id, gamiya_id, due_date, round_number')
        .inFilter('id', roundIds.toList());
    final roundById = {
      for (final round in rounds) round['id'] as String: round,
    };
    // The `contribution_status` view derives Cairo-calendar overdue state
    // server-side; the raw table streamed over Realtime does not carry it.
    final contributionIds = rows.map((row) => row['id'] as String).toList();
    final statuses = await _client
        .from('contribution_status')
        .select('contribution_id, overdue')
        .inFilter('contribution_id', contributionIds);
    final overdueById = {
      for (final entry in statuses)
        entry['contribution_id'] as String: entry['overdue'] as bool? ?? false,
    };
    return [
      for (final row in rows)
        Contribution.fromJson({
          ...row,
          'gamiya_id':
              row['gamiya_id'] ?? roundById[row['round_id']]?['gamiya_id'],
          'due_date': roundById[row['round_id']]?['due_date'],
          'round_number': roundById[row['round_id']]?['round_number'],
          'display_name': names[row['user_id']],
          'overdue': overdueById[row['id']] ?? row['overdue'],
        }),
    ];
  }

  @override
  Future<void> claim(String contributionId) =>
      _rpc('claim_contribution', {'p_contribution_id': contributionId});

  @override
  Future<void> confirm(String contributionId) =>
      _rpc('confirm_contribution', {'p_contribution_id': contributionId});

  @override
  Future<void> reject(String contributionId, String reason) => _rpc(
    'reject_contribution',
    {'p_contribution_id': contributionId, 'p_reason': reason},
  );

  Future<void> _rpc(String name, Map<String, dynamic> params) async {
    try {
      await _client.rpc<void>(name, params: params);
    } on Object catch (error) {
      throw mapException(error);
    }
  }
}
