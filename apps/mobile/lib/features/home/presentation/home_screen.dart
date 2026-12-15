import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gamiya/core/errors/app_error.dart';
import 'package:gamiya/core/errors/app_error_localizer.dart';
import 'package:gamiya/core/router/app_router.dart';
import 'package:gamiya/features/auth/presentation/auth_controller.dart';
import 'package:gamiya/features/contributions/domain/contribution.dart';
import 'package:gamiya/features/contributions/presentation/contribution_providers.dart';
import 'package:gamiya/features/gamiyas/domain/gamiya.dart';
import 'package:gamiya/features/gamiyas/domain/money.dart';
import 'package:gamiya/features/gamiyas/presentation/gamiya_providers.dart';
import 'package:gamiya/features/notifications/presentation/notification_providers.dart';
import 'package:gamiya/l10n/generated/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Home screen showing groups joined by the current user.
class HomeScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final gamiyas = ref.watch(myGamiyasProvider);
    final dues = ref.watch(myDuesProvider);
    final unreadCount =
        ref
            .watch(myNotificationsProvider)
            .asData
            ?.value
            .where((item) => item.isUnread)
            .length ??
        0;
    final authState = ref.watch(authControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.myGamiyasTitle),
        actions: [
          IconButton(
            key: const Key('home-notifications'),
            tooltip: l10n.notificationsTitle,
            onPressed: () => context.push(AppRoutes.notifications),
            icon: Badge(
              isLabelVisible: unreadCount > 0,
              label: Text('$unreadCount'),
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
          IconButton(
            tooltip: l10n.profileAction,
            onPressed: () => context.go(AppRoutes.profile),
            icon: const Icon(Icons.person_outline),
          ),
          IconButton(
            key: const Key('home-sign-out'),
            tooltip: l10n.signOutAction,
            onPressed: authState.isLoading
                ? null
                : () async {
                    await ref
                        .read(messagingCoordinatorProvider)
                        .handleSignOut();
                    if (!context.mounted) return;
                    await ref.read(authControllerProvider.notifier).signOut();
                  },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(
        child: gamiyas.when(
          loading: () => const _GamiyaSkeletonList(),
          error: (error, _) => _LoadError(
            message: error is AppError
                ? error.localizedMessage(l10n)
                : l10n.gamiyaLoadError,
            onRetry: () => ref.invalidate(myGamiyasProvider),
          ),
          data: (items) => items.isEmpty
              ? _EmptyState(
                  dues: dues,
                  onCreate: () => context.push(AppRoutes.createGamiya),
                  onJoin: () => context.push(AppRoutes.joinGamiya),
                )
              : _GamiyaList(
                  gamiyas: items,
                  dues: dues,
                  onCreate: () => context.push(AppRoutes.createGamiya),
                  onJoin: () => context.push(AppRoutes.joinGamiya),
                ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const new({required this.dues, required this.onCreate, required this.onJoin});

  final AsyncValue<List<Contribution>> dues;
  final VoidCallback onCreate;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _MyDuesSection(dues: dues),
              const SizedBox(height: 24),
              Icon(
                Icons.savings_outlined,
                size: 72,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 20),
              Text(
                l10n.gamiyaEmptyTitle,
                style: theme.textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                l10n.gamiyaEmptyBody,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              FilledButton.icon(
                key: const Key('create-gamiya'),
                onPressed: onCreate,
                icon: const Icon(Icons.add),
                label: Text(l10n.createGamiyaAction),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: const Key('join-gamiya'),
                onPressed: onJoin,
                icon: const Icon(Icons.group_add_outlined),
                label: Text(l10n.joinGamiyaAction),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GamiyaList extends StatelessWidget {
  const new({
    required this.gamiyas,
    required this.dues,
    required this.onCreate,
    required this.onJoin,
  });

  final List<Gamiya> gamiyas;
  final AsyncValue<List<Contribution>> dues;
  final VoidCallback onCreate;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 96),
      children: [
        _MyDuesSection(dues: dues),
        const SizedBox(height: 16),
        for (final gamiya in gamiyas) ...[
          _GamiyaCard(gamiya: gamiya),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 8),
        OutlinedButton.icon(
          key: const Key('home-join-gamiya'),
          onPressed: onJoin,
          icon: const Icon(Icons.group_add_outlined),
          label: Text(l10n.joinGamiyaAction),
        ),
      ],
    );
  }
}

class _GamiyaCard extends StatelessWidget {
  const new({required this.gamiya});

  final Gamiya gamiya;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final status = switch (gamiya.status) {
      'draft' => l10n.gamiyaStatusDraft,
      'cancelled' => l10n.gamiyaStatusCancelled,
      'active' => l10n.gamiyaStatusActive,
      'completed' => l10n.gamiyaStatusCompleted,
      _ => l10n.gamiyaStatusDraft,
    };
    final startDate = MaterialLocalizations.of(context)
        .formatCompactDate(gamiya.startDate);

    return Card(
      child: InkWell(
        key: Key('gamiya-${gamiya.id}'),
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push(AppRoutes.gamiyaDetailPath(gamiya.id)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(gamiya.name, style: theme.textTheme.titleLarge),
                  ),
                  Chip(label: Text(status)),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${l10n.gamiyaContribution}: '
                '${formatPiasters(gamiya.contributionAmount, l10n.localeName)}',
              ),
              const SizedBox(height: 4),
              Text(
                '${l10n.gamiyaMembersCount(gamiya.maxMembers)} · '
                '$startDate',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Outstanding dues from the `my_dues()` RPC, with overdue styling.
class _MyDuesSection extends StatelessWidget {
  const new({required this.dues});

  final AsyncValue<List<Contribution>> dues;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.myDuesTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        dues.when(
          loading: () => const LinearProgressIndicator(),
          error: (error, _) => Text(
            error is AppError
                ? error.localizedMessage(l10n)
                : l10n.contributionLoadError,
          ),
          data: (items) {
            if (items.isEmpty) return Text(l10n.myDuesEmpty);
            return Column(
              children: [
                for (final due in items) _DueTile(due: due, l10n: l10n),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _DueTile extends StatelessWidget {
  const new({required this.due, required this.l10n});

  final Contribution due;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date = MaterialLocalizations.of(context)
        .formatMediumDate(due.dueDate);
    final roundLabel = due.roundNumber == null
        ? (due.gamiyaName ?? l10n.myDuesTitle)
        : '${due.gamiyaName ?? ''} · '
              '${l10n.scheduleRoundLabel(due.roundNumber!)}';
    final status = due.overdue
        ? l10n.contributionOverdue
        : due.status == 'claimed'
        ? l10n.contributionStatusClaimed
        : due.hasRejectedClaim
        ? l10n.contributionStatusRejected
        : l10n.contributionStatusPending;
    return Card(
      color: due.overdue
          ? theme.colorScheme.errorContainer.withValues(alpha: .28)
          : null,
      margin: const EdgeInsetsDirectional.only(bottom: 8),
      child: ListTile(
        key: Key('my-due-${due.id}'),
        title: Text(roundLabel),
        subtitle: Text(
          '${formatPiasters(due.amount, l10n.localeName)} · '
          '${l10n.scheduleDueDateLabel}: $date',
        ),
        trailing: Chip(
          label: Text(status),
          side: BorderSide(
            color: due.overdue
                ? theme.colorScheme.error
                : theme.colorScheme.primary,
          ),
        ),
        onTap: () => context.push(
          AppRoutes.gamiyaRoundPath(
            due.gamiyaId,
            due.roundId,
            due.roundNumber ?? 0,
          ),
        ),
      ),
    );
  }
}

/// Skeleton placeholders shown while the gamiya list loads.
class _GamiyaSkeletonList extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final skeletonColor = theme.colorScheme.surfaceContainerHighest;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (var i = 0; i < 3; i++)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 20,
                    width: 160,
                    decoration: BoxDecoration(
                      color: skeletonColor,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    height: 14,
                    width: 220,
                    decoration: BoxDecoration(
                      color: skeletonColor,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 14,
                    width: 140,
                    decoration: BoxDecoration(
                      color: skeletonColor,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _LoadError extends StatelessWidget {
  const new({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, color: theme.colorScheme.error, size: 48),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(l10n.retry),
            ),
          ],
        ),
      ),
    );
  }
}
