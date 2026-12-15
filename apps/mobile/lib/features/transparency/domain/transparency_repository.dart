import 'package:gamiya/features/transparency/domain/activity_feed_item.dart';
import 'package:gamiya/features/transparency/domain/ledger_row.dart';
import 'package:gamiya/features/transparency/domain/member_statement_row.dart';

/// Data access contract for transparency reads.
abstract interface class TransparencyRepository {
  /// One keyset page of the activity feed, newest first.
  Future<List<ActivityFeedItem>> fetchFeedPage(
    String gamiyaId, {
    DateTime? cursorCreatedAt,
    String? cursorId,
    int limit = 30,
  });

  /// Per-member paid/pending/to-receive totals for a gamiya.
  Future<List<MemberStatementRow>> statement(String gamiyaId);

  /// Full contribution ledger (organizer only, enforced by the RPC).
  Future<List<LedgerRow>> ledgerExport(String gamiyaId);
}
