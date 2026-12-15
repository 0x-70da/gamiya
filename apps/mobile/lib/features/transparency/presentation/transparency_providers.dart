import 'package:gamiya/core/supabase/supabase_client_provider.dart';
import 'package:gamiya/features/transparency/data/supabase_transparency_repository.dart';
import 'package:gamiya/features/transparency/domain/activity_feed_item.dart';
import 'package:gamiya/features/transparency/domain/ledger_row.dart';
import 'package:gamiya/features/transparency/domain/member_statement_row.dart';
import 'package:gamiya/features/transparency/domain/transparency_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'transparency_providers.g.dart';

/// Provides the transparency repository.
@Riverpod(keepAlive: true)
TransparencyRepository transparencyRepository(Ref ref) =>
    SupabaseTransparencyRepository(ref.watch(supabaseClientProvider));

/// Paginated activity feed for one gamiya (keyset cursor held in state).
@riverpod
class ActivityFeed extends _$ActivityFeed {
  static const _pageSize = 30;

  List<ActivityFeedItem> _items = [];
  bool _hasMore = true;
  bool _loadingMore = false;

  @override
  Future<List<ActivityFeedItem>> build(String gamiyaId) async {
    final page = await ref
        .watch(transparencyRepositoryProvider)
        .fetchFeedPage(gamiyaId);
    _items = page;
    _hasMore = page.length == _pageSize;
    return page;
  }

  /// Appends the next keyset page. No-op when exhausted or already loading.
  Future<void> loadMore() async {
    if (_loadingMore || !_hasMore || _items.isEmpty) return;
    _loadingMore = true;
    try {
      final last = _items.last;
      final page = await ref
          .read(transparencyRepositoryProvider)
          .fetchFeedPage(
            gamiyaId,
            cursorCreatedAt: last.createdAt,
            cursorId: last.id,
          );
      _items = [..._items, ...page];
      _hasMore = page.length == _pageSize;
      state = AsyncData(_items);
    } on Object catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    } finally {
      _loadingMore = false;
    }
  }
}

/// Loads per-member statement totals for one gamiya.
@riverpod
Future<List<MemberStatementRow>> memberStatement(Ref ref, String gamiyaId) =>
    ref.watch(transparencyRepositoryProvider).statement(gamiyaId);

/// Loads the full ledger export for one gamiya (organizer only upstream).
@riverpod
Future<List<LedgerRow>> ledgerExport(Ref ref, String gamiyaId) =>
    ref.watch(transparencyRepositoryProvider).ledgerExport(gamiyaId);
