import 'package:gamiya/features/notifications/domain/notification_item.dart';
import 'package:gamiya/l10n/generated/app_localizations.dart';

/// Localized title/body for a stored notification, mirroring the copy the
/// `send-push` Edge Function renders per recipient locale.
extension NotificationCopy on NotificationItem {
  String localizedTitle(AppLocalizations l10n) => switch (type) {
    'member_joined' => l10n.notifMemberJoinedTitle,
    'payment_claimed' => l10n.notifPaymentClaimedTitle,
    'payment_confirmed' => l10n.notifPaymentConfirmedTitle,
    'payment_rejected' => l10n.notifPaymentRejectedTitle,
    'round_started' => l10n.notifRoundStartedTitle,
    'recipient_you' => l10n.notifRecipientYouTitle,
    'due_reminder' => l10n.notifDueReminderTitle,
    'overdue_organizer' => l10n.notifOverdueOrganizerTitle,
    _ => l10n.appName,
  };

  String localizedBody(AppLocalizations l10n) {
    final name = gamiyaName ?? '';
    return switch (type) {
      'member_joined' => l10n.notifMemberJoinedBody(name),
      'payment_claimed' => l10n.notifPaymentClaimedBody(name),
      'payment_confirmed' => l10n.notifPaymentConfirmedBody(name),
      'payment_rejected' => l10n.notifPaymentRejectedBody(name),
      'round_started' => l10n.notifRoundStartedBody(name),
      'recipient_you' => l10n.notifRecipientYouBody(name),
      'due_reminder' => switch (stage) {
        'd2' => l10n.notifDueReminderD2Body(name),
        'd1' => l10n.notifDueReminderD1Body(name),
        _ => l10n.notifDueReminderD0Body(name),
      },
      'overdue_organizer' => l10n.notifOverdueOrganizerBody(name),
      _ => '',
    };
  }
}
