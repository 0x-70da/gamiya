import 'package:gamiya/core/cache/last_known_cache.dart';
import 'package:gamiya/core/errors/app_error.dart';
import 'package:gamiya/core/errors/app_error_mapper.dart';
import 'package:gamiya/features/gamiyas/data/supabase_gamiya_data_source.dart';
import 'package:gamiya/features/gamiyas/domain/gamiya.dart';
import 'package:gamiya/features/gamiyas/domain/gamiya_repository.dart';

/// Maps Supabase records to the gamiya domain contract.
///
/// Read paths keep a last-known JSON snapshot: when a refresh fails (for
/// example offline), the cached rows are returned instead of an error.
class SupabaseGamiyaRepository implements GamiyaRepository {
  const new(this._dataSource, {this._cache = const LastKnownCache()});

  final SupabaseGamiyaDataSource _dataSource;
  final LastKnownCache _cache;

  /// Cache keys are namespaced by user id so one account's last-known rows
  /// are never served to a different account on the same device.
  String _gamiyasCacheKey() =>
      'gamiya-cache:gamiyas-list:${_dataSource.currentUserId ?? 'anon'}';

  String _scheduleCacheKey(String gamiyaId) =>
      'gamiya-cache:schedule-$gamiyaId:${_dataSource.currentUserId ?? 'anon'}';

  @override
  Future<List<Gamiya>> listMyGamiyas() async {
    // Captured once: an account switch mid-fetch must not retarget the
    // write/read to the new user's namespace.
    final cacheKey = _gamiyasCacheKey();
    try {
      final ids = await _dataSource.listMyGamiyaIds();
      final rows = await _dataSource.getGamiyas(ids);
      try {
        await _cache.put(cacheKey, rows);
      } on Object {
        // A cache write failure must not discard a successful read.
      }
      return rows.map(Gamiya.fromJson).toList();
    } on Object catch (error) {
      final mapped = mapException(error);
      final cached = mapped is NetworkError ? await _cache.get(cacheKey) : null;
      if (cached is List) {
        return [
          for (final row in cached)
            Gamiya.fromJson(Map<String, dynamic>.from(row as Map)),
        ];
      }
      throw mapped;
    }
  }

  @override
  Future<Gamiya> getGamiya(String gamiyaId) async {
    try {
      return Gamiya.fromJson(await _dataSource.getGamiya(gamiyaId));
    } on Object catch (error) {
      throw mapException(error);
    }
  }

  @override
  Stream<List<GamiyaMember>> watchMembers(String gamiyaId) async* {
    try {
      await for (final rows in _dataSource.watchMembershipRows(gamiyaId)) {
        yield [
          for (final row in rows)
            GamiyaMember(
              userId: row['user_id'] as String,
              displayName: row['display_name'] as String?,
              role: row['role'] as String,
              joinedAt: DateTime.parse(row['joined_at'] as String),
              payoutPosition: row['payout_position'] as int?,
            ),
        ];
      }
    } on Object catch (error) {
      throw mapException(error);
    }
  }

  @override
  Future<List<GamiyaRound>> getSchedule(String gamiyaId) async {
    final cacheKey = _scheduleCacheKey(gamiyaId);
    try {
      final rows = await _dataSource.getSchedule(gamiyaId);
      try {
        await _cache.put(cacheKey, rows);
      } on Object {
        // A cache write failure must not discard a successful read.
      }
      return [for (final row in rows) _roundFromRow(row)];
    } on Object catch (error) {
      final mapped = mapException(error);
      final cached = mapped is NetworkError ? await _cache.get(cacheKey) : null;
      if (cached is List) {
        return [
          for (final row in cached)
            _roundFromRow(Map<String, dynamic>.from(row as Map)),
        ];
      }
      throw mapped;
    }
  }

  @override
  Stream<List<GamiyaRound>> watchSchedule(String gamiyaId) async* {
    try {
      await for (final rows in _dataSource.watchScheduleRows(gamiyaId)) {
        yield [for (final row in rows) _roundFromRow(row)];
      }
    } on Object catch (error) {
      throw mapException(error);
    }
  }

  GamiyaRound _roundFromRow(Map<String, dynamic> row) => GamiyaRound(
    id: row['id'] as String,
    roundNumber: row['round_number'] as int,
    recipientId: row['recipient_id'] as String,
    recipientName: row['recipient_name'] as String?,
    dueDate: DateTime.parse(row['due_date'] as String),
    status: row['status'] as String,
  );

  @override
  Future<String> createGamiya(GamiyaDraftInput input) async {
    try {
      return await _dataSource.createGamiya(
        name: input.name.trim(),
        contributionAmount: input.contributionAmount,
        frequency: input.frequency,
        startDate: input.startDate,
        payoutOrderMode: input.payoutOrderMode,
        maxMembers: input.maxMembers,
      );
    } on Object catch (error) {
      throw mapException(error);
    }
  }

  @override
  Future<String> createInvite(String gamiyaId) async {
    try {
      return await _dataSource.createInvite(gamiyaId);
    } on Object catch (error) {
      throw mapException(error);
    }
  }

  @override
  Future<String> joinGamiya(String code) async {
    try {
      return await _dataSource.joinGamiya(code.trim().toUpperCase());
    } on Object catch (error) {
      throw mapException(error);
    }
  }

  @override
  Future<void> leaveGamiya(String gamiyaId) async {
    try {
      await _dataSource.leaveGamiya(gamiyaId);
    } on Object catch (error) {
      throw mapException(error);
    }
  }

  @override
  Future<void> removeMember(String gamiyaId, String userId) async {
    try {
      await _dataSource.removeMember(gamiyaId, userId);
    } on Object catch (error) {
      throw mapException(error);
    }
  }

  @override
  Future<void> cancelGamiya(String gamiyaId) async {
    try {
      await _dataSource.cancelGamiya(gamiyaId);
    } on Object catch (error) {
      throw mapException(error);
    }
  }

  @override
  Future<void> reorderPayout(String gamiyaId, List<String> userIds) async {
    try {
      await _dataSource.reorderPayout(gamiyaId, userIds);
    } on Object catch (error) {
      throw mapException(error);
    }
  }

  @override
  Future<void> startGamiya(String gamiyaId) async {
    try {
      await _dataSource.startGamiya(gamiyaId);
    } on Object catch (error) {
      throw mapException(error);
    }
  }
}
