import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gamiya/core/analytics/analytics_providers.dart';
import 'package:gamiya/core/errors/app_error.dart';
import 'package:gamiya/core/errors/app_error_localizer.dart';
import 'package:gamiya/core/router/app_router.dart';
import 'package:gamiya/features/auth/presentation/auth_controller.dart';
import 'package:gamiya/features/contributions/domain/contribution.dart';
import 'package:gamiya/features/contributions/presentation/contribution_providers.dart';
import 'package:gamiya/features/gamiyas/domain/gamiya.dart';
import 'package:gamiya/features/gamiyas/domain/money.dart';
import 'package:gamiya/features/gamiyas/presentation/gamiya_providers.dart';
import 'package:gamiya/l10n/generated/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Contribution ledger and actions for one payout round.
class RoundDetailScreen extends ConsumerStatefulWidget {
  const new({
    required this.gamiyaId,
    required this.roundId,
    required this.roundNumber,
    super.key,
  });

  final String gamiyaId;
  final String roundId;
  final int roundNumber;

  @override
  ConsumerState<RoundDetailScreen> createState() => _RoundDetailScreenState();
}

class _RoundDetailScreenState extends ConsumerState<RoundDetailScreen> {
  final Map<String, String> _optimisticStatuses = {};
  final Set<String> _busyIds = {};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final contributions = ref.watch(roundContributionsProvider(widget.roundId));
    final gamiya = ref.watch(gamiyaByIdProvider(widget.gamiyaId));
    final rounds = ref.watch(gamiyaScheduleProvider(widget.gamiyaId));
    final userId =
        ref.watch(authControllerProvider).value?.id ??
        ref.read(authRepositoryProvider).currentUser?.id;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.roundNumber > 0
              ? l10n.contributionRoundTitle(widget.roundNumber)
              : l10n.contributionRoundTitleGeneric,
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref
            ..invalidate(roundContributionsProvider(widget.roundId))
            ..invalidate(gamiyaScheduleProvider(widget.gamiyaId))
            ..invalidate(gamiyaByIdProvider(widget.gamiyaId));
          await ref.read(roundContributionsProvider(widget.roundId).future);
        },
        child: ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 24),
          children: [
            gamiya.when(
              data: (group) => Text(
                group.name,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => Text(l10n.gamiyaLoadError),
            ),
            const SizedBox(height: 12),
            rounds.when(
              data: (items) {
                final round = items
                    .where((item) => item.id == widget.roundId)
                    .firstOrNull;
                if (round == null) return const SizedBox.shrink();
                return _RoundProgress(
                  round: round,
                  contributions: contributions.asData?.value ?? const [],
                  l10n: l10n,
                );
              },
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => const SizedBox.shrink(),
            ),
            const SizedBox(height: 16),
            contributions.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, _) => Column(
                children: [
                  Text(
                    error is AppError
                        ? error.localizedMessage(l10n)
                        : l10n.contributionLoadError,
                  ),
                  TextButton(
                    onPressed: () => ref.invalidate(
                      roundContributionsProvider(widget.roundId),
                    ),
                    child: Text(l10n.retry),
                  ),
                ],
              ),
              data: (items) {
                if (items.isEmpty) {
                  return Center(child: Text(l10n.contributionEmpty));
                }
                final organizerId = gamiya.asData?.value.organizerId;
                final round = rounds.asData?.value
                    .where((item) => item.id == widget.roundId)
                    .firstOrNull;
                final canConfirm =
                    userId == organizerId || userId == round?.recipientId;
                final isRoundActive = round?.status == 'active';
                return Column(
                  children: [
                    for (final item in items)
                      _ContributionTile(
                        contribution: item,
                        displayStatus:
                            _optimisticStatuses[item.id] ?? item.status,
                        currentUserId: userId,
                        canConfirm: canConfirm,
                        isRoundActive: isRoundActive,
                        isBusy: _busyIds.contains(item.id),
                        l10n: l10n,
                        onClaim: () => _mutate(item, 'claimed'),
                        onConfirm: () => _mutate(item, 'confirmed'),
                        onReject: () => _reject(item),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () =>
                  context.go(AppRoutes.gamiyaSchedulePath(widget.gamiyaId)),
              icon: const Icon(Icons.calendar_month_outlined),
              label: Text(l10n.scheduleTitle),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _mutate(Contribution contribution, String nextStatus) async {
    final oldStatus =
        _optimisticStatuses[contribution.id] ?? contribution.status;
    setState(() {
      _busyIds.add(contribution.id);
      _optimisticStatuses[contribution.id] = nextStatus;
    });
    var succeeded = false;
    try {
      final repository = ref.read(contributionRepositoryProvider);
      switch (nextStatus) {
        case 'claimed':
          await repository.claim(contribution.id);
        case 'confirmed':
          await repository.confirm(contribution.id);
      }
      succeeded = true;
      ref
          .read(analyticsTrackerProvider)
          .recordEvent(
            nextStatus == 'claimed'
                ? 'contribution_claimed'
                : 'contribution_confirmed',
          );
      ref
        ..invalidate(roundContributionsProvider(widget.roundId))
        ..invalidate(gamiyaScheduleProvider(widget.gamiyaId))
        ..invalidate(gamiyaByIdProvider(widget.gamiyaId))
        ..invalidate(myDuesProvider);
    } on Object catch (error) {
      if (mounted) {
        setState(() => _optimisticStatuses[contribution.id] = oldStatus);
        final l10n = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is AppError
                  ? error.localizedMessage(l10n)
                  : l10n.contributionActionError,
            ),
          ),
        );
      }
    }
    if (succeeded) {
      // Wait for the refreshed stream, then drop the optimistic overlay so
      // later remote transitions are shown as-is.
      try {
        await ref.read(roundContributionsProvider(widget.roundId).future);
      } on Object catch (_) {
        // The mutation already succeeded; the stream will recover on its own.
      }
    }
    if (mounted) {
      setState(() {
        _busyIds.remove(contribution.id);
        if (succeeded) _optimisticStatuses.remove(contribution.id);
      });
    }
  }

  Future<void> _reject(Contribution contribution) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => const _RejectReasonDialog(),
    );
    if (reason == null || reason.isEmpty) return;
    final oldStatus =
        _optimisticStatuses[contribution.id] ?? contribution.status;
    setState(() {
      _busyIds.add(contribution.id);
      _optimisticStatuses[contribution.id] = 'pending';
    });
    var succeeded = false;
    try {
      await ref
          .read(contributionRepositoryProvider)
          .reject(contribution.id, reason);
      succeeded = true;
      ref
          .read(analyticsTrackerProvider)
          .recordEvent(
            nextStatus == 'claimed'
                ? 'contribution_claimed'
                : 'contribution_confirmed',
          );
      ref
        ..invalidate(roundContributionsProvider(widget.roundId))
        ..invalidate(myDuesProvider);
    } on Object catch (error) {
      if (mounted) {
        setState(() => _optimisticStatuses[contribution.id] = oldStatus);
        final l10n = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is AppError
                  ? error.localizedMessage(l10n)
                  : l10n.contributionActionError,
            ),
          ),
        );
      }
    }
    if (succeeded) {
      try {
        await ref.read(roundContributionsProvider(widget.roundId).future);
      } on Object catch (_) {
        // The rejection already succeeded; the stream will recover on its own.
      }
    }
    if (mounted) {
      setState(() {
        _busyIds.remove(contribution.id);
        if (succeeded) _optimisticStatuses.remove(contribution.id);
      });
    }
  }
}

/// Owns its text controller so it is disposed with the dialog, after the
/// exit animation has finished using it.
class _RejectReasonDialog extends StatefulWidget {
  const new();

  @override
  State<_RejectReasonDialog> createState() => _RejectReasonDialogState();
}

class _RejectReasonDialogState extends State<_RejectReasonDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.contributionRejectTitle),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 500,
        decoration: InputDecoration(labelText: l10n.contributionRejectReason),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancelAction),
        ),
        FilledButton(
          onPressed: () {
            final trimmed = _controller.text.trim();
            if (trimmed.isNotEmpty) Navigator.pop(context, trimmed);
          },
          child: Text(l10n.contributionRejectAction),
        ),
      ],
    );
  }
}

class _RoundProgress extends StatelessWidget {
  const new({
    required this.round,
    required this.contributions,
    required this.l10n,
  });
  final GamiyaRound round;
  final List<Contribution> contributions;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final confirmed = contributions
        .where((item) => item.status == 'confirmed')
        .length;
    final progress = contributions.isEmpty
        ? 0.0
        : confirmed / contributions.length;
    // Overdue is derived server-side against the Cairo calendar date and
    // arrives on each contribution; never compare against the device clock.
    final overdue =
        round.status == 'active' &&
        contributions.any((item) => item.overdue && item.status != 'confirmed');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${l10n.contributionProgress}: $confirmed/${contributions.length}',
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: contributions.isEmpty ? null : progress,
            ),
            const SizedBox(height: 8),
            Text(
              '${l10n.scheduleRecipientLabel}: '
              '${round.recipientName ?? l10n.memberUnknownName}',
              style: overdue
                  ? TextStyle(color: Theme.of(context).colorScheme.error)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _ContributionTile extends StatelessWidget {
  const new({
    required this.contribution,
    required this.displayStatus,
    required this.currentUserId,
    required this.canConfirm,
    required this.isRoundActive,
    required this.isBusy,
    required this.l10n,
    required this.onClaim,
    required this.onConfirm,
    required this.onReject,
  });

  final Contribution contribution;
  final String displayStatus;
  final String? currentUserId;
  final bool canConfirm;
  final bool isRoundActive;
  final bool isBusy;
  final AppLocalizations l10n;
  final VoidCallback onClaim;
  final VoidCallback onConfirm;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOverdue = contribution.overdue && displayStatus != 'confirmed';
    final label = switch (displayStatus) {
      'claimed' => l10n.contributionStatusClaimed,
      'confirmed' => l10n.contributionStatusConfirmed,
      'rejected' => l10n.contributionStatusRejected,
      _ =>
        contribution.hasRejectedClaim
            ? l10n.contributionStatusRejected
            : l10n.contributionStatusPending,
    };
    final tint = isOverdue
        ? theme.colorScheme.error
        : theme.colorScheme.primary;
    return Card(
      color: isOverdue
          ? theme.colorScheme.errorContainer.withValues(alpha: .28)
          : null,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    contribution.memberName ?? l10n.memberUnknownName,
                  ),
                ),
                Chip(
                  label: Text(label),
                  side: BorderSide(color: tint),
                ),
              ],
            ),
            Text(formatPiasters(contribution.amount, l10n.localeName)),
            if (contribution.rejectReason case final reason?
                when reason.isNotEmpty)
              Text('${l10n.contributionRejectReason}: $reason'),
            if (isOverdue)
              Text(l10n.contributionOverdue, style: TextStyle(color: tint)),
            if (isBusy) const LinearProgressIndicator(),
            if (isRoundActive &&
                currentUserId == contribution.userId &&
                (displayStatus == 'pending' || displayStatus == 'rejected'))
              TextButton.icon(
                key: Key('claim-${contribution.id}'),
                onPressed: isBusy ? null : onClaim,
                icon: const Icon(Icons.check_circle_outline),
                label: Text(l10n.contributionClaimAction),
              ),
            if (isRoundActive && canConfirm && displayStatus == 'claimed')
              Wrap(
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: isBusy ? null : onConfirm,
                    child: Text(l10n.contributionConfirmAction),
                  ),
                  TextButton(
                    onPressed: isBusy ? null : onReject,
                    child: Text(l10n.contributionRejectAction),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
