import 'package:gamiya/features/transparency/domain/ledger_row.dart';

/// Builds the organizer CSV export from ledger rows.
///
/// Pure and deterministic (RFC 4180 quoting) so widget/unit tests can
/// snapshot the exact output.
String buildLedgerCsv(List<LedgerRow> rows) {
  final buffer = StringBuffer()
    ..write('round_number,due_date,payer_name,recipient_name,')
    ..write('amount_piasters,status,claimed_at,confirmed_at\n');
  for (final row in rows) {
    final fields = [
      row.roundNumber.toString(),
      _date(row.dueDate),
      row.payerName,
      row.recipientName,
      row.amount.toString(),
      row.status,
      if (row.claimedAt == null)
        ''
      else
        row.claimedAt!.toUtc().toIso8601String(),
      if (row.confirmedAt == null)
        ''
      else
        row.confirmedAt!.toUtc().toIso8601String(),
    ];
    buffer.writeln(fields.map(_quote).join(','));
  }
  return buffer.toString();
}

String _date(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

String _quote(String value) {
  var field = value;
  // Neutralize spreadsheet formula injection from user-controlled names.
  if (field.isNotEmpty &&
      const {'=', '+', '-', '@', '\t', '\r'}.contains(field[0])) {
    field = "'$field";
  }
  if (!field.contains(',') &&
      !field.contains('"') &&
      !field.contains('\n') &&
      !field.contains('\r')) {
    return field;
  }
  return '"${field.replaceAll('"', '""')}"';
}
