import 'package:gamiya/features/transparency/domain/activity_feed_item.dart';
import 'package:gamiya/l10n/generated/app_localizations.dart';

/// Localized title for an activity event type.
extension ActivityCopy on ActivityFeedItem {
  String localizedTitle(AppLocalizations l10n) => switch (eventType) {
    'gamiya_created' => l10n.activityGamiyaCreated,
    'gamiya_draft_updated' => l10n.activityGamiyaDraftUpdated,
    'invite_created' => l10n.activityInviteCreated,
    'invite_revoked' => l10n.activityInviteRevoked,
    'member_joined' => l10n.activityMemberJoined,
    'member_left' => l10n.activityMemberLeft,
    'member_removed' => l10n.activityMemberRemoved,
    'gamiya_cancelled' => l10n.activityGamiyaCancelled,
    'payout_order_updated' => l10n.activityPayoutOrderUpdated,
    'random_draw_generated' => l10n.activityRandomDrawGenerated,
    'gamiya_started' => l10n.activityGamiyaStarted,
    'contribution_claimed' => l10n.activityContributionClaimed,
    'contribution_rejected' => l10n.activityContributionRejected,
    'contribution_confirmed' => l10n.activityContributionConfirmed,
    'round_completed' => l10n.activityRoundCompleted,
    'round_activated' => l10n.activityRoundActivated,
    'gamiya_completed' => l10n.activityGamiyaCompleted,
    _ => l10n.activityTitle,
  };
}
