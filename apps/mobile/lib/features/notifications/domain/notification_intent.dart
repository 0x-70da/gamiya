/// A validated navigation intent parsed from a push payload or a stored
/// notification row. Payload fields are untrusted input: only the known
/// string fields below are read, and routing still goes through the
/// RLS-protected screens.
sealed class NotificationIntent {
  const new();

  /// Parses an FCM `data` map. Returns null for malformed payloads.
  static NotificationIntent? fromPushData(Map<String, dynamic> data) {
    final gamiyaId = _uuid(data['gamiya_id']);
    if (gamiyaId == null) return null;
    final roundId = _uuid(data['round_id']);
    if (roundId != null) {
      return RoundIntent(gamiyaId: gamiyaId, roundId: roundId);
    }
    return GamiyaIntent(gamiyaId: gamiyaId);
  }

  static String? _uuid(Object? value) {
    if (value is! String || value.isEmpty) return null;
    final parsed = Uri.tryParse(value);
    if (parsed == null || parsed.scheme.isNotEmpty) return null;
    // Accept only canonical UUID text to keep junk out of route params.
    final canonical = RegExp(
      '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-'
      r'[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    );
    return canonical.hasMatch(value) ? value : null;
  }
}

/// Opens a gamiya's details.
final class GamiyaIntent extends NotificationIntent {
  const new({required this.gamiyaId});

  final String gamiyaId;
}

/// Opens one round's contribution ledger ([roundNumber] 0 when unknown).
final class RoundIntent extends NotificationIntent {
  const new({
    required this.gamiyaId,
    required this.roundId,
    this.roundNumber = 0,
  });

  final String gamiyaId;
  final String roundId;
  final int roundNumber;
}
