import 'package:gamiya/features/gamiyas/domain/gamiya.dart';

/// Data access contract for gamiya membership flows.
abstract interface class GamiyaRepository {
  /// Loads groups joined by the authenticated user.
  Future<List<Gamiya>> listMyGamiyas();

  /// Loads one group visible to the authenticated user.
  Future<Gamiya> getGamiya(String gamiyaId);

  /// Streams the current members and subsequent Realtime changes.
  Stream<List<GamiyaMember>> watchMembers(String gamiyaId);

  /// Loads the payout schedule visible to the authenticated gamiya members.
  Future<List<GamiyaRound>> getSchedule(String gamiyaId);

  /// Streams the payout schedule and subsequent Realtime round changes.
  Stream<List<GamiyaRound>> watchSchedule(String gamiyaId);

  /// Creates a draft and its organizer membership atomically.
  Future<String> createGamiya(GamiyaDraftInput input);

  /// Creates an invite code for a draft owned by the current user.
  Future<String> createInvite(String gamiyaId);

  /// Joins a draft by its invite code.
  Future<String> joinGamiya(String code);

  /// Leaves a draft as a non-organizer member.
  Future<void> leaveGamiya(String gamiyaId);

  /// Removes a member from a draft as its organizer.
  Future<void> removeMember(String gamiyaId, String userId);

  /// Cancels a draft as its organizer.
  Future<void> cancelGamiya(String gamiyaId);

  /// Persists an exact manual payout ordering for a draft.
  Future<void> reorderPayout(String gamiyaId, List<String> userIds);

  /// Starts a draft and creates its schedule atomically.
  Future<void> startGamiya(String gamiyaId);
}
