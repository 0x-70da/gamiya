import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gamiya/core/errors/app_error.dart';
import 'package:gamiya/core/errors/app_error_localizer.dart';
import 'package:gamiya/core/router/app_router.dart';
import 'package:gamiya/features/notifications/domain/notification_item.dart';
import 'package:gamiya/features/notifications/presentation/notification_copy.dart';
import 'package:gamiya/features/notifications/presentation/notification_providers.dart';
import 'package:gamiya/l10n/generated/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// In-app notification center: the durable inbox behind push delivery.
class NotificationCenterScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final notifications = ref.watch(myNotificationsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.notificationsTitle)),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(myNotificationsProvider);
            await ref.read(myNotificationsProvider.future);
          },
          child: notifications.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const Icon(Icons.notifications_off_outlined, size: 48),
                      const SizedBox(height: 12),
                      Text(
                        error is AppError
                            ? error.localizedMessage(l10n)
                            : l10n.notificationsLoadError,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: () =>
                            ref.invalidate(myNotificationsProvider),
                        icon: const Icon(Icons.refresh),
                        label: Text(l10n.retry),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            data: (items) {
              if (items.isEmpty) {
                return ListView(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          const Icon(Icons.notifications_none, size: 48),
                          const SizedBox(height: 12),
                          Text(l10n.notificationsEmpty),
                        ],
                      ),
                    ),
                  ],
                );
              }
              return ListView.builder(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 24),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
                  return _NotificationTile(
                    item: item,
                    l10n: l10n,
                    onTap: () => _open(context, ref, item),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    NotificationItem item,
  ) async {
    if (item.isUnread) {
      await ref
          .read(notificationRepositoryProvider)
          .markRead(item.id)
          .catchError((Object _) async {});
      ref.invalidate(myNotificationsProvider);
    }
    if (!context.mounted) return;
    final gamiyaId = item.gamiyaId;
    final roundId = item.roundId;
    if (gamiyaId != null && roundId != null) {
      await context.push(AppRoutes.gamiyaRoundPath(gamiyaId, roundId, 0));
    } else if (gamiyaId != null) {
      await context.push(AppRoutes.gamiyaDetailPath(gamiyaId));
    }
  }
}

class _NotificationTile extends StatelessWidget {
  const new({required this.item, required this.l10n, required this.onTap});

  final NotificationItem item;
  final AppLocalizations l10n;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date = MaterialLocalizations.of(context)
        .formatMediumDate(item.createdAt);
    final icon = switch (item.type) {
      'member_joined' => Icons.person_add_outlined,
      'payment_claimed' => Icons.how_to_reg_outlined,
      'payment_confirmed' => Icons.check_circle_outline,
      'payment_rejected' => Icons.cancel_outlined,
      'round_started' => Icons.play_circle_outline,
      'recipient_you' => Icons.emoji_events_outlined,
      'overdue_organizer' => Icons.warning_amber_outlined,
      _ => Icons.notifications_outlined,
    };
    return Card(
      margin: const EdgeInsetsDirectional.only(bottom: 8),
      child: ListTile(
        key: Key('notification-${item.id}'),
        leading: Icon(icon),
        title: Text(
          item.localizedTitle(l10n),
          style: item.isUnread
              ? theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                )
              : null,
        ),
        subtitle: Text('${item.localizedBody(l10n)}\n$date'),
        isThreeLine: true,
        trailing: item.isUnread
            ? Icon(Icons.circle, size: 10, color: theme.colorScheme.primary)
            : null,
        onTap: onTap,
      ),
    );
  }
}
