import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gamiya/core/errors/app_error.dart';
import 'package:gamiya/core/errors/app_error_localizer.dart';
import 'package:gamiya/features/transparency/domain/activity_feed_item.dart';
import 'package:gamiya/features/transparency/presentation/activity_copy.dart';
import 'package:gamiya/features/transparency/presentation/transparency_providers.dart';
import 'package:gamiya/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Paginated activity feed for one gamiya (keyset pagination on scroll).
class ActivityFeedScreen extends ConsumerStatefulWidget {
  const new({required this.gamiyaId, super.key});

  final String gamiyaId;

  @override
  ConsumerState<ActivityFeedScreen> createState() => _ActivityFeedScreenState();
}

class _ActivityFeedScreenState extends ConsumerState<ActivityFeedScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 200) {
      unawaited(
        ref.read(activityFeedProvider(widget.gamiyaId).notifier).loadMore(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final feed = ref.watch(activityFeedProvider(widget.gamiyaId));
    final notifier = ref.read(activityFeedProvider(widget.gamiyaId).notifier);
    final items = feed.asData?.value.items ?? const [];
    final loadError = feed.asData?.value.loadMoreError ?? feed.asError?.error;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.activityTitle)),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(activityFeedProvider(widget.gamiyaId));
            await ref.read(activityFeedProvider(widget.gamiyaId).future);
          },
          child: _buildBody(context, l10n, items, loadError, notifier),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    AppLocalizations l10n,
    List<ActivityFeedItem> items,
    Object? loadError,
    ActivityFeed notifier,
  ) {
    if (items.isEmpty) {
      if (loadError != null) {
        return ListView(
          children: [
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(Icons.error_outline, size: 48),
                  const SizedBox(height: 12),
                  Text(
                    loadError is AppError
                        ? loadError.localizedMessage(l10n)
                        : l10n.activityLoadError,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () =>
                        ref.invalidate(activityFeedProvider(widget.gamiyaId)),
                    icon: const Icon(Icons.refresh),
                    label: Text(l10n.retry),
                  ),
                ],
              ),
            ),
          ],
        );
      }
      return ListView(
        children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Icon(Icons.history, size: 48),
                const SizedBox(height: 12),
                Text(l10n.activityEmpty),
              ],
            ),
          ),
        ],
      );
    }
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 24),
      itemCount: items.length + (loadError != null ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == items.length) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: TextButton.icon(
              key: const Key('activity-load-more-retry'),
              onPressed: () => unawaited(notifier.loadMore()),
              icon: const Icon(Icons.refresh),
              label: Text(l10n.retry),
            ),
          );
        }
        return _ActivityTile(item: items[index], l10n: l10n);
      },
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const new({required this.item, required this.l10n});

  final ActivityFeedItem item;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date = MaterialLocalizations.of(context)
        .formatMediumDate(item.createdAt.toLocal());
    final icon = switch (item.eventType) {
      'member_joined' => Icons.person_add_outlined,
      'contribution_claimed' => Icons.how_to_reg_outlined,
      'contribution_confirmed' => Icons.check_circle_outline,
      'contribution_rejected' => Icons.cancel_outlined,
      'gamiya_cancelled' => Icons.cancel_outlined,
      'gamiya_completed' => Icons.emoji_events_outlined,
      'gamiya_started' => Icons.play_circle_outline,
      _ => Icons.history,
    };
    final reason = item.payload['reason'] as String?;
    return Card(
      margin: const EdgeInsetsDirectional.only(bottom: 8),
      child: ListTile(
        key: Key('activity-${item.id}'),
        leading: Icon(icon),
        title: Text(item.localizedTitle(l10n)),
        subtitle: Text(
          [
            if (item.actorName != null) item.actorName!,
            if (reason != null && reason.isNotEmpty) reason,
            date,
          ].join(' · '),
        ),
        isThreeLine: reason != null && reason.isNotEmpty,
        titleTextStyle: theme.textTheme.titleSmall,
      ),
    );
  }
}
