import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gamiya/core/errors/app_error.dart';
import 'package:gamiya/core/errors/app_error_localizer.dart';
import 'package:gamiya/core/errors/app_error_mapper.dart';
import 'package:gamiya/core/router/app_router.dart';
import 'package:gamiya/features/auth/presentation/auth_controller.dart';
import 'package:gamiya/features/gamiyas/domain/gamiya.dart';
import 'package:gamiya/features/gamiyas/presentation/gamiya_providers.dart';
import 'package:gamiya/l10n/generated/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Lets an organizer resolve payout order and view the generated rounds.
class GamiyaScheduleScreen extends ConsumerWidget {
  const new({required this.gamiyaId, super.key});

  /// ID of the group whose schedule is shown.
  final String gamiyaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final gamiya = ref.watch(gamiyaByIdProvider(gamiyaId));
    final members = ref.watch(gamiyaMembersProvider(gamiyaId));
    final schedule = ref.watch(gamiyaScheduleProvider(gamiyaId));
    final userId =
        ref.watch(authControllerProvider).value?.id ??
        ref.read(authRepositoryProvider).currentUser?.id;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.scheduleTitle)),
      body: SafeArea(
        child: gamiya.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _ScheduleError(
            message: error is AppError
                ? error.localizedMessage(l10n)
                : l10n.gamiyaLoadError,
            onRetry: () => ref.invalidate(gamiyaByIdProvider(gamiyaId)),
          ),
          data: (value) => members.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => _ScheduleError(
              message: error is AppError
                  ? error.localizedMessage(l10n)
                  : l10n.gamiyaLoadError,
              onRetry: () => ref.invalidate(gamiyaMembersProvider(gamiyaId)),
            ),
            data: (items) => _ScheduleContent(
              gamiya: value,
              members: items,
              schedule: schedule,
              isOrganizer: userId == value.organizerId,
            ),
          ),
        ),
      ),
    );
  }
}

class _ScheduleContent extends ConsumerStatefulWidget {
  const new({
    required this.gamiya,
    required this.members,
    required this.schedule,
    required this.isOrganizer,
  });

  final Gamiya gamiya;
  final List<GamiyaMember> members;
  final AsyncValue<List<GamiyaRound>> schedule;
  final bool isOrganizer;

  @override
  ConsumerState<_ScheduleContent> createState() => _ScheduleContentState();
}

class _ScheduleContentState extends ConsumerState<_ScheduleContent> {
  late List<GamiyaMember> _orderedMembers;
  late String _memberSignature;
  bool _orderSaved = false;

  @override
  void initState() {
    super.initState();
    _syncOrder();
  }

  @override
  void didUpdateWidget(covariant _ScheduleContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextSignature = _signature(widget.members);
    if (nextSignature != _memberSignature) _syncOrder();
  }

  void _syncOrder() {
    _memberSignature = _signature(widget.members);
    final positions = widget.members.map((member) => member.payoutPosition);
    _orderSaved =
        positions.every((position) => position != null) &&
        positions.toSet().length == widget.members.length;
    _orderedMembers = [...widget.members];
    if (_orderSaved) {
      _orderedMembers.sort(
        (left, right) => left.payoutPosition!.compareTo(right.payoutPosition!),
      );
    } else {
      _orderedMembers.sort((left, right) {
        final byJoinDate = left.joinedAt.compareTo(right.joinedAt);
        return byJoinDate != 0
            ? byJoinDate
            : left.userId.compareTo(right.userId);
      });
    }
  }

  String _signature(List<GamiyaMember> members) => members
      .map((member) => '${member.userId}:${member.payoutPosition ?? ''}')
      .join('|');

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDraft = widget.gamiya.status == 'draft';
    final canStart = widget.isOrganizer && isDraft;
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 24),
      children: [
        if (isDraft) ...[
          Text(
            widget.gamiya.payoutOrderMode == 'manual'
                ? l10n.payoutOrderInstruction
                : l10n.payoutRandomWillReveal,
            style: theme.textTheme.bodyLarge,
            textAlign: TextAlign.start,
          ),
          const SizedBox(height: 12),
          if (widget.isOrganizer && widget.gamiya.payoutOrderMode == 'manual')
            _manualOrderEditor(context, l10n)
          else if (!widget.isOrganizer)
            Text(l10n.payoutOrderWaitingOrganizer),
          if (canStart) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('gamiya-start'),
              onPressed:
                  ref.watch(gamiyaActionsProvider) ||
                      (widget.gamiya.payoutOrderMode == 'manual' &&
                          !_orderSaved)
                  ? null
                  : () => _start(context, l10n),
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(l10n.startGamiyaAction),
            ),
          ],
        ] else
          _generatedSchedule(context, l10n),
      ],
    );
  }

  Widget _manualOrderEditor(BuildContext context, AppLocalizations l10n) =>
      Column(
        children: [
          ReorderableListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _orderedMembers.length,
            onReorderItem: (oldIndex, newIndex) {
              setState(() {
                final member = _orderedMembers.removeAt(oldIndex);
                _orderedMembers.insert(newIndex, member);
                _orderSaved = false;
              });
            },
            itemBuilder: (context, index) {
              final member = _orderedMembers[index];
              return Card(
                key: ValueKey(member.userId),
                margin: const EdgeInsetsDirectional.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(child: Text('${index + 1}')),
                  title: Text(member.displayName ?? l10n.memberUnknownName),
                  trailing: ReorderableDragStartListener(
                    index: index,
                    child: const Icon(Icons.drag_handle),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('gamiya-save-payout-order'),
            onPressed:
                ref.watch(gamiyaActionsProvider) || _orderedMembers.isEmpty
                ? null
                : () => _saveOrder(context, l10n),
            icon: const Icon(Icons.save_outlined),
            label: Text(l10n.payoutOrderSave),
          ),
          if (_orderSaved) ...[
            const SizedBox(height: 8),
            Text(l10n.payoutOrderSaved),
          ],
        ],
      );

  Widget _generatedSchedule(BuildContext context, AppLocalizations l10n) =>
      widget.schedule.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (error, _) => _ScheduleError(
          message: error is AppError
              ? error.localizedMessage(l10n)
              : l10n.scheduleLoadError,
          onRetry: () =>
              ref.invalidate(gamiyaScheduleProvider(widget.gamiya.id)),
        ),
        data: (rounds) {
          if (rounds.isEmpty) return Center(child: Text(l10n.scheduleEmpty));
          final title = widget.gamiya.payoutOrderMode == 'random'
              ? l10n.scheduleDrawTitle
              : l10n.scheduleManualTitle;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              for (final round in rounds)
                _RoundCard(
                  round: round,
                  l10n: l10n,
                  onTap: () => context.push(
                    AppRoutes.gamiyaRoundPath(
                      widget.gamiya.id,
                      round.id,
                      round.roundNumber,
                    ),
                  ),
                ),
            ],
          );
        },
      );

  Future<void> _saveOrder(BuildContext context, AppLocalizations l10n) async {
    try {
      await ref
          .read(gamiyaActionsProvider.notifier)
          .reorderPayout(
            widget.gamiya.id,
            _orderedMembers.map((member) => member.userId).toList(),
          );
      if (!context.mounted) return;
      setState(() => _orderSaved = true);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.payoutOrderSaved)));
    } on Object catch (error) {
      if (context.mounted) {
        _showError(context, mapException(error).localizedMessage(l10n));
      }
    }
  }

  Future<void> _start(BuildContext context, AppLocalizations l10n) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.startGamiyaConfirmTitle),
        content: Text(l10n.startGamiyaConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.wizardBack),
          ),
          FilledButton(
            key: const Key('gamiya-start-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.confirmAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await ref
          .read(gamiyaActionsProvider.notifier)
          .startGamiya(widget.gamiya.id);
    } on Object catch (error) {
      if (context.mounted) {
        _showError(context, mapException(error).localizedMessage(l10n));
      }
    }
  }
}

class _RoundCard extends StatelessWidget {
  const new({required this.round, required this.l10n, required this.onTap});

  final GamiyaRound round;
  final AppLocalizations l10n;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final date = MaterialLocalizations.of(context)
        .formatMediumDate(round.dueDate);
    final status = switch (round.status) {
      'active' => l10n.scheduleStatusActive,
      'completed' => l10n.scheduleStatusCompleted,
      _ => l10n.scheduleStatusUpcoming,
    };
    return Card(
      margin: const EdgeInsetsDirectional.only(bottom: 8),
      child: ListTile(
        key: Key('schedule-round-${round.id}'),
        onTap: onTap,
        title: Text(l10n.scheduleRoundLabel(round.roundNumber)),
        subtitle: Text(
          '${l10n.scheduleRecipientLabel}: '
          '${round.recipientName ?? l10n.memberUnknownName}\n'
          '${l10n.scheduleDueDateLabel}: $date',
        ),
        isThreeLine: true,
        trailing: Text(status, textAlign: TextAlign.end),
      ),
    );
  }
}

class _ScheduleError extends StatelessWidget {
  const new({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: Text(AppLocalizations.of(context).retry),
          ),
        ],
      ),
    ),
  );
}

void _showError(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
