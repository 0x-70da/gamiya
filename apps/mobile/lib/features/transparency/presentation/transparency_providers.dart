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

/// Immutable feed state: loaded [items] plus the last page-load error.
class ActivityFeedState {
  const new({this.items = const [], this.loadMoreError});

  final List<ActivityFeedItem> items;
  final Object? loadMoreError;
}

/// Paginated activity feed for one gamiya (keyset cursor held in state).
@riverpod
class ActivityFeed extends _$ActivityFeed {
  static const _pageSize = 30;

  List<ActivityFeedItem> _items = [];
  bool _hasMore = true;
  bool _loadingMore = false;
  int _generation = 0;

  @override
  Future<ActivityFeedState> build(String gamiyaId) async {
    final generation = ++_generation;
    final page = await ref
        .watch(transparencyRepositoryProvider)
        .fetchFeedPage(gamiyaId);
    if (generation != _generation) return ActivityFeedState(items: _items);
    _items = page;
    _hasMore = page.length == _pageSize;
    return ActivityFeedState(items: page);
  }

  /// Appends the next keyset page. No-op when exhausted or already loading.
  /// On failure the loaded items remain in state with the error recorded so
  /// the screen can offer an inline retry.
  Future<void> loadMore() async {
    if (_loadingMore || !_hasMore || _items.isEmpty) return;
    _loadingMore = true;
    final generation = _generation;
    try {
      final last = _items.last;
      final page = await ref
          .read(transparencyRepositoryProvider)
          .fetchFeedPage(
            gamiyaId,
            cursorCreatedAt: last.createdAt,
            cursorId: last.id,
          );
      if (generation != _generation) return;
      _items = [..._items, ...page];
      _hasMore = page.length == _pageSize;
      state = AsyncData(ActivityFeedState(items: _items));
    } on Object catch (error) {
      if (generation == _generation) {
        state = AsyncData(
          ActivityFeedState(items: _items, loadMoreError: error),
        );
      }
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
