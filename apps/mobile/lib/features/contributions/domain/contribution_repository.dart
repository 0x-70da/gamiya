import 'package:gamiya/features/contributions/domain/contribution.dart';

/// Data access contract for tracking contributions.
abstract interface class ContributionRepository {
  Stream<List<Contribution>> watchRound(String roundId);
  Future<List<Contribution>> myDues();
  Future<void> claim(String contributionId);
  Future<void> confirm(String contributionId);
  Future<void> reject(String contributionId, String reason);
}
