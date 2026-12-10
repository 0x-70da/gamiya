/// A savings group visible to the current user.
class Gamiya {
  const new({
    required this.id,
    required this.name,
    required this.organizerId,
    required this.contributionAmount,
    required this.frequency,
    required this.startDate,
    required this.payoutOrderMode,
    required this.maxMembers,
    required this.status,
  });

  /// Builds a group from a Supabase row.
  factory fromJson(Map<String, dynamic> json) => Gamiya(
    id: json['id'] as String,
    name: json['name'] as String,
    organizerId: json['organizer_id'] as String,
    contributionAmount: (json['contribution_amount'] as num).toInt(),
    frequency: json['frequency'] as String,
    startDate: DateTime.parse(json['start_date'] as String),
    payoutOrderMode: json['payout_order_mode'] as String,
    maxMembers: json['max_members'] as int,
    status: json['status'] as String,
  );

  /// Stable group identifier.
  final String id;

  /// User-facing group name.
  final String name;

  /// Auth user ID of the organizer.
  final String organizerId;

  /// Contribution in integer piasters.
  final int contributionAmount;

  /// `weekly`, `biweekly`, or `monthly`.
  final String frequency;

  /// Calendar start date returned by the database.
  final DateTime startDate;

  /// `manual` or `random` payout order mode.
  final String payoutOrderMode;

  /// Capacity, including the organizer.
  final int maxMembers;

  /// Current state such as `draft` or `cancelled`.
  final String status;
}

/// A member row with the display name allowed by the co-member profile policy.
class GamiyaMember {
  const new({
    required this.userId,
    required this.displayName,
    required this.role,
    required this.joinedAt,
    this.payoutPosition,
  });

  /// Supabase Auth user ID.
  final String userId;

  /// Member name, or a localized fallback when the profile is unavailable.
  final String? displayName;

  /// `organizer` or `member`.
  final String role;

  /// Time the member joined.
  final DateTime joinedAt;

  /// Saved manual or resolved random payout position, if one exists.
  final int? payoutPosition;
}

/// A generated payout round visible to every member of its gamiya.
class GamiyaRound {
  const new({
    required this.id,
    required this.roundNumber,
    required this.recipientId,
    required this.recipientName,
    required this.dueDate,
    required this.status,
  });

  /// Stable round identifier.
  final String id;

  /// One-based position in the schedule.
  final int roundNumber;

  /// Auth user ID receiving this round's pot.
  final String recipientId;

  /// Profile display name, if readable.
  final String? recipientName;

  /// Cairo calendar date from the database.
  final DateTime dueDate;

  /// `upcoming`, `active`, or `completed`.
  final String status;
}

/// Validated input for creating a draft.
class GamiyaDraftInput {
  const new({
    required this.name,
    required this.contributionAmount,
    required this.frequency,
    required this.startDate,
    required this.payoutOrderMode,
    required this.maxMembers,
  });

  /// Trimmed group name.
  final String name;

  /// Positive amount in integer piasters.
  final int contributionAmount;

  /// Contribution frequency.
  final String frequency;

  /// Selected calendar date.
  final DateTime startDate;

  /// Requested payout order mode.
  final String payoutOrderMode;

  /// Maximum number of members, including the organizer.
  final int maxMembers;
}
