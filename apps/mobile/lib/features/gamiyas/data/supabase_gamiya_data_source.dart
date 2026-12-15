import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Retries a read up to three times with short backoff (network blips).
Future<T> _readWithRetry<T>(Future<T> Function() operation) async {
  const delays = [Duration(milliseconds: 200), Duration(milliseconds: 600)];
  for (var attempt = 0; attempt < 3; attempt++) {
    try {
      return await operation();
    } on Exception {
      if (attempt == 2) rethrow;
      await Future<void>.delayed(delays[attempt]);
    }
  }
  throw StateError('read failed');
}

/// Supabase table, RPC, and Realtime operations for gamiyas.
class SupabaseGamiyaDataSource {
  const new(this._client);

  final SupabaseClient _client;

  /// Selects gamiya IDs from the current user's memberships.
  Future<List<String>> listMyGamiyaIds() async {
    final userId = _requireUserId();
    final rows = await _readWithRetry(
      () =>
          _client.from('memberships').select('gamiya_id').eq('user_id', userId),
    );
    return rows.map((row) => row['gamiya_id'] as String).toSet().toList();
  }

  /// Loads group rows by ID.
  Future<List<Map<String, dynamic>>> getGamiyas(List<String> ids) async {
    if (ids.isEmpty) return [];
    final rows = await _readWithRetry(
      () => _client
          .from('gamiyas')
          .select(
            'id, name, organizer_id, contribution_amount, '
            'frequency, start_date, payout_order_mode, '
            'max_members, status, created_at',
          )
          .inFilter('id', ids)
          .order('created_at', ascending: false),
    );
    return rows;
  }

  /// Loads one group visible under membership RLS.
  Future<Map<String, dynamic>> getGamiya(String gamiyaId) => _client
      .from('gamiyas')
      .select(
        'id, name, organizer_id, contribution_amount, frequency, start_date, '
        'payout_order_mode, max_members, status',
      )
      .eq('id', gamiyaId)
      .single();

  /// Emits the current member rows and subsequent database changes.
  Stream<List<Map<String, dynamic>>> watchMembershipRows(String gamiyaId) =>
      _client
          .from('memberships')
          .stream(primaryKey: ['gamiya_id', 'user_id'])
          .eq('gamiya_id', gamiyaId)
          .order('joined_at')
          .asyncMap(_attachMemberProfiles);

  Future<List<Map<String, dynamic>>> _attachMemberProfiles(
    List<Map<String, dynamic>> memberships,
  ) async {
    if (memberships.isEmpty) return [];
    final userIds = memberships.map((row) => row['user_id'] as String).toSet();
    final profiles = await _client
        .from('profiles')
        .select('id, display_name')
        .inFilter('id', userIds.toList());
    final namesById = {
      for (final profile in profiles)
        profile['id'] as String: profile['display_name'] as String,
    };
    return [
      for (final membership in memberships)
        {...membership, 'display_name': namesById[membership['user_id']]},
    ];
  }

  /// Emits generated rounds and subsequent database changes.
  Stream<List<Map<String, dynamic>>> watchScheduleRows(String gamiyaId) =>
      _client
          .from('rounds')
          .stream(primaryKey: ['id'])
          .eq('gamiya_id', gamiyaId)
          .asyncMap(_attachRecipientNames);

  /// Loads generated rounds and the member profile for each recipient.
  Future<List<Map<String, dynamic>>> getSchedule(String gamiyaId) async {
    final rows = await _client
        .from('rounds')
        .select('id, round_number, recipient_id, due_date, status')
        .eq('gamiya_id', gamiyaId)
        .order('round_number');
    return await _attachRecipientNames(rows);
  }

  Future<List<Map<String, dynamic>>> _attachRecipientNames(
    List<Map<String, dynamic>> rows,
  ) async {
    if (rows.isEmpty) return [];
    final sorted = [...rows]
      ..sort(
        (left, right) => (left['round_number'] as int).compareTo(
          right['round_number'] as int,
        ),
      );
    final recipientIds = sorted
        .map((row) => row['recipient_id'] as String)
        .toSet()
        .toList();
    final profiles = await _client
        .from('profiles')
        .select('id, display_name')
        .inFilter('id', recipientIds);
    final namesById = {
      for (final profile in profiles)
        profile['id'] as String: profile['display_name'] as String,
    };
    return [
      for (final row in sorted)
        {...row, 'recipient_name': namesById[row['recipient_id']]},
    ];
  }

  /// Calls the `create_gamiya` RPC.
  Future<String> createGamiya({
    required String name,
    required int contributionAmount,
    required String frequency,
    required DateTime startDate,
    required String payoutOrderMode,
    required int maxMembers,
  }) => _client.rpc<String>(
    'create_gamiya',
    params: {
      'p_name': name,
      'p_contribution_amount': contributionAmount,
      'p_frequency': frequency,
      'p_start_date': _dateOnly(startDate),
      'p_payout_order_mode': payoutOrderMode,
      'p_max_members': maxMembers,
    },
  );

  /// Calls the `create_invite` RPC.
  Future<String> createInvite(String gamiyaId) =>
      _client.rpc<String>('create_invite', params: {'p_gamiya_id': gamiyaId});

  /// Calls the `join_gamiya` RPC.
  Future<String> joinGamiya(String code) =>
      _client.rpc<String>('join_gamiya', params: {'p_code': code});

  /// Calls the `leave_gamiya` RPC.
  Future<void> leaveGamiya(String gamiyaId) async {
    await _client.rpc<void>('leave_gamiya', params: {'p_gamiya_id': gamiyaId});
  }

  /// Calls the `remove_member` RPC.
  Future<void> removeMember(String gamiyaId, String userId) async {
    await _client.rpc<void>(
      'remove_member',
      params: {'p_gamiya_id': gamiyaId, 'p_user_id': userId},
    );
  }

  /// Calls the `cancel_gamiya` RPC.
  Future<void> cancelGamiya(String gamiyaId) async {
    await _client.rpc<void>('cancel_gamiya', params: {'p_gamiya_id': gamiyaId});
  }

  /// Calls the `reorder_payout` RPC.
  Future<void> reorderPayout(String gamiyaId, List<String> userIds) async {
    await _client.rpc<void>(
      'reorder_payout',
      params: {'p_gamiya_id': gamiyaId, 'p_user_ids': userIds},
    );
  }

  /// Calls the `start_gamiya` RPC.
  Future<void> startGamiya(String gamiyaId) async {
    await _client.rpc<void>('start_gamiya', params: {'p_gamiya_id': gamiyaId});
  }

  String? get currentUserId => _client.auth.currentUser?.id;

  String _requireUserId() {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw const AuthException('User is not authenticated');
    }
    return userId;
  }

  String _dateOnly(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}
