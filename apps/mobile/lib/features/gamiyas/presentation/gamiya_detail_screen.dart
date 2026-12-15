import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gamiya/core/errors/app_error.dart';
import 'package:gamiya/core/errors/app_error_localizer.dart';
import 'package:gamiya/core/errors/app_error_mapper.dart';
import 'package:gamiya/core/router/app_router.dart';
import 'package:gamiya/features/auth/presentation/auth_controller.dart';
import 'package:gamiya/features/gamiyas/domain/gamiya.dart';
import 'package:gamiya/features/gamiyas/domain/money.dart';
import 'package:gamiya/features/gamiyas/presentation/gamiya_providers.dart';
import 'package:gamiya/l10n/generated/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

/// Shows group settings, member roles, invite sharing, and draft actions.
class GamiyaDetailScreen extends ConsumerWidget {
  const new({required this.gamiyaId, super.key});

  /// ID of the group to display.
  final String gamiyaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final gamiya = ref.watch(gamiyaByIdProvider(gamiyaId));
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.gamiyaDetailsTitle),
        leading: IconButton(
          tooltip: l10n.homeTitle,
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: SafeArea(
        child: gamiya.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _DetailError(
            message: error is AppError
                ? error.localizedMessage(l10n)
                : l10n.gamiyaLoadError,
            onRetry: () => ref.invalidate(gamiyaByIdProvider(gamiyaId)),
          ),
          data: (value) => _GamiyaDetailContent(gamiya: value),
        ),
      ),
    );
  }
}

class _GamiyaDetailContent extends ConsumerWidget {
  const new({required this.gamiya});

  final Gamiya gamiya;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final members = ref.watch(gamiyaMembersProvider(gamiya.id));
    final userId =
        ref.watch(authControllerProvider).value?.id ??
        ref.read(authRepositoryProvider).currentUser?.id;
    final isOrganizer = userId == gamiya.organizerId;
    final canManageDraft = isOrganizer && gamiya.status == 'draft';
    final isBusy = ref.watch(gamiyaActionsProvider);
    final theme = Theme.of(context);
    final contribution = formatPiasters(
      gamiya.contributionAmount,
      l10n.localeName,
    );
    final startDate = MaterialLocalizations.of(context)
        .formatMediumDate(gamiya.startDate);

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(gamiya.name, style: theme.textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text(
                  '${l10n.gamiyaContribution}: '
                  '$contribution',
                ),
                const SizedBox(height: 4),
                Text(
                  '${l10n.gamiyaMembersCount(gamiya.maxMembers)} · '
                  '$startDate',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        if (gamiya.status == 'active') ...[
          _CurrentRoundCard(gamiya: gamiya),
          const SizedBox(height: 8),
        ],
        if (gamiya.status == 'active' || canManageDraft) ...[
          OutlinedButton.icon(
            key: const Key('gamiya-open-schedule'),
            onPressed: () =>
                context.push(AppRoutes.gamiyaSchedulePath(gamiya.id)),
            icon: const Icon(Icons.calendar_month_outlined),
            label: Text(l10n.scheduleOpenAction),
          ),
          const SizedBox(height: 8),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              key: const Key('gamiya-open-activity'),
              onPressed: () =>
                  context.push(AppRoutes.gamiyaActivityPath(gamiya.id)),
              icon: const Icon(Icons.history),
              label: Text(l10n.activityTitle),
            ),
            OutlinedButton.icon(
              key: const Key('gamiya-open-statement'),
              onPressed: () =>
                  context.push(AppRoutes.gamiyaStatementPath(gamiya.id)),
              icon: const Icon(Icons.account_balance_wallet_outlined),
              label: Text(l10n.statementTitle),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text(l10n.membersTitle, style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        members.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, _) => _InlineError(
            message: error is AppError
                ? error.localizedMessage(l10n)
                : l10n.gamiyaLoadError,
            onRetry: () => ref.invalidate(gamiyaMembersProvider(gamiya.id)),
          ),
          data: (items) => Column(
            children: [
              for (final member in items)
                _MemberTile(
                  member: member,
                  isOrganizer: isOrganizer,
                  canManageDraft: canManageDraft,
                  isBusy: isBusy,
                  onRemove: () => _removeMember(context, ref, member, l10n),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        if (canManageDraft) ...[
          FilledButton.icon(
            key: const Key('gamiya-create-invite'),
            onPressed: isBusy ? null : () => _createInvite(context, ref, l10n),
            icon: const Icon(Icons.share_outlined),
            label: Text(l10n.inviteAction),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('gamiya-cancel'),
            onPressed: isBusy ? null : () => _cancel(context, ref, l10n),
            icon: const Icon(Icons.cancel_outlined),
            label: Text(l10n.cancelGamiyaAction),
          ),
        ] else if (gamiya.status == 'draft' && !isOrganizer)
          OutlinedButton.icon(
            key: const Key('gamiya-leave'),
            onPressed: isBusy ? null : () => _leave(context, ref, l10n),
            icon: const Icon(Icons.logout),
            label: Text(l10n.leaveGamiyaAction),
          ),
      ],
    );
  }

  Future<void> _createInvite(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    try {
      final code = await ref
          .read(gamiyaActionsProvider.notifier)
          .createInvite(gamiya.id);
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.inviteCodeLabel),
          content: SelectableText(
            code,
            key: const Key('invite-code'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(letterSpacing: 4),
          ),
          actions: [
            TextButton(
              key: const Key('invite-dialog-close'),
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.wizardBack),
            ),
            FilledButton.icon(
              key: const Key('share-invite'),
              onPressed: () async {
                await SharePlus.instance.share(
                  ShareParams(
                    text:
                        '${l10n.inviteShareMessage(gamiya.name, code)}\n'
                        'com.gamiya.app://auth/invite?code=$code',
                  ),
                );
              },
              icon: const Icon(Icons.share_outlined),
              label: Text(l10n.inviteAction),
            ),
          ],
        ),
      );
    } on Object catch (error) {
      if (context.mounted) {
        _showError(context, mapException(error).localizedMessage(l10n));
      }
    }
  }

  Future<void> _removeMember(
    BuildContext context,
    WidgetRef ref,
    GamiyaMember member,
    AppLocalizations l10n,
  ) async {
    try {
      await ref
          .read(gamiyaActionsProvider.notifier)
          .removeMember(gamiya.id, member.userId);
    } on Object catch (error) {
      if (context.mounted) {
        _showError(context, mapException(error).localizedMessage(l10n));
      }
    }
  }

  Future<void> _leave(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final confirmed = await _confirm(context, l10n.gamiyaLeaveConfirm, l10n);
    if (!confirmed || !context.mounted) return;
    try {
      await ref.read(gamiyaActionsProvider.notifier).leaveGamiya(gamiya.id);
      if (context.mounted) context.go(AppRoutes.home);
    } on Object catch (error) {
      if (context.mounted) {
        _showError(context, mapException(error).localizedMessage(l10n));
      }
    }
  }

  Future<void> _cancel(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final confirmed = await _confirm(context, l10n.gamiyaCancelConfirm, l10n);
    if (!confirmed || !context.mounted) return;
    try {
      await ref.read(gamiyaActionsProvider.notifier).cancelGamiya(gamiya.id);
      if (context.mounted) context.go(AppRoutes.home);
    } on Object catch (error) {
      if (context.mounted) {
        _showError(context, mapException(error).localizedMessage(l10n));
      }
    }
  }
}

class _MemberTile extends StatelessWidget {
  const new({
    required this.member,
    required this.isOrganizer,
    required this.canManageDraft,
    required this.isBusy,
    required this.onRemove,
  });

  final GamiyaMember member;
  final bool isOrganizer;
  final bool canManageDraft;
  final bool isBusy;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isGroupOrganizer = member.role == 'organizer';
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.person_outline)),
        title: Text(member.displayName ?? l10n.memberUnknownName),
        subtitle: Text(isGroupOrganizer ? l10n.organizerRole : l10n.memberRole),
        trailing: isOrganizer && canManageDraft && !isGroupOrganizer
            ? IconButton(
                key: Key('remove-member-${member.userId}'),
                tooltip: l10n.removeMemberAction,
                onPressed: isBusy ? null : onRemove,
                icon: const Icon(Icons.person_remove_outlined),
              )
            : null,
      ),
    );
  }
}

class _CurrentRoundCard extends ConsumerWidget {
  const new({required this.gamiya});

  final Gamiya gamiya;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final schedule = ref.watch(gamiyaScheduleProvider(gamiya.id));
    return schedule.when(
      loading: () =>
          const Card(child: ListTile(leading: CircularProgressIndicator())),
      error: (error, _) => Card(
        child: ListTile(
          title: Text(l10n.scheduleLoadError),
          trailing: IconButton(
            tooltip: l10n.retry,
            onPressed: () => ref.invalidate(gamiyaScheduleProvider(gamiya.id)),
            icon: const Icon(Icons.refresh),
          ),
        ),
      ),
      data: (rounds) {
        final current = rounds.where((round) => round.status == 'active');
        if (current.isEmpty) return const SizedBox.shrink();
        final round = current.first;
        final date = MaterialLocalizations.of(context)
            .formatMediumDate(round.dueDate);
        return Card(
          child: ListTile(
            key: const Key('gamiya-current-round'),
            leading: const CircleAvatar(
              child: Icon(Icons.event_available_outlined),
            ),
            title: Text(l10n.scheduleRoundLabel(round.roundNumber)),
            subtitle: Text(
              '${round.recipientName ?? l10n.memberUnknownName} · $date',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(
              AppRoutes.gamiyaRoundPath(gamiya.id, round.id, round.roundNumber),
            ),
          ),
        );
      },
    );
  }
}

class _DetailError extends StatelessWidget {
  const new({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: _InlineError(message: message, onRetry: onRetry),
  );
}

class _InlineError extends StatelessWidget {
  const new({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: Text(l10n.retry),
          ),
        ],
      ),
    );
  }
}

Future<bool> _confirm(
  BuildContext context,
  String message,
  AppLocalizations l10n,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.wizardBack),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.confirmAction),
          ),
        ],
      ),
    ) ??
    false;

void _showError(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
