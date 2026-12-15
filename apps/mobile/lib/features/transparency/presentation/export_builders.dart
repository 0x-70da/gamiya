import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;

import 'package:gamiya/features/gamiyas/domain/money.dart';
import 'package:gamiya/features/transparency/domain/ledger_row.dart';
import 'package:gamiya/features/transparency/domain/member_statement_row.dart';
import 'package:gamiya/l10n/generated/app_localizations.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Plain-text statement summary for sharing (fully localized).
String buildStatementSummaryText({
  required AppLocalizations l10n,
  required String gamiyaName,
  required List<MemberStatementRow> rows,
}) {
  final lines = <String>[l10n.statementTitle, gamiyaName, ''];
  for (final row in rows) {
    lines.add(
      '${row.displayName}: '
      '${l10n.statementPaidLabel} '
      '${formatPiasters(row.paidAmount, l10n.localeName)} · '
      '${l10n.statementPendingLabel} '
      '${formatPiasters(row.pendingAmount, l10n.localeName)} · '
      '${l10n.statementToReceiveLabel} '
      '${formatPiasters(row.toReceiveAmount, l10n.localeName)}',
    );
  }
  return lines.join('\n');
}

/// Loads the bundled Tajawal font for PDFs when available.
///
/// Arabic glyphs render, but the pure-Dart pdf package does not shape
/// joining letters, so Arabic names may appear disconnected in PDFs; the
/// shared text summary and CSV remain fully correct.
Future<pw.Font?> _loadPdfFont(String asset) async {
  try {
    final data = await rootBundle.load(asset);
    return pw.Font.ttf(data);
  } on Object {
    return null;
  }
}

/// PDF statement (English labels; Arabic names may render disconnected —
/// see [_loadPdfFont]).
Future<Uint8List> buildStatementPdf({
  required String gamiyaName,
  required List<MemberStatementRow> rows,
}) async {
  final font = await _loadPdfFont('assets/fonts/Tajawal-Regular.ttf');
  final boldFont = await _loadPdfFont('assets/fonts/Tajawal-Bold.ttf');
  final document = pw.Document(title: 'Gamiya statement')
    ..addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Text(
            'Gamiya statement - $gamiyaName',
            style: pw.TextStyle(
              font: boldFont,
              fontSize: 18,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 12),
          for (final row in rows)
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 8),
              child: pw.Text(
                '${row.displayName} (${row.role}) - '
                'Paid: ${row.paidCount} (${row.paidAmount} piasters) · '
                'Pending: ${row.pendingCount} '
                '(${row.pendingAmount} piasters) · '
                'To receive: ${row.toReceiveCount} '
                '(${row.toReceiveAmount} piasters)',
                style: pw.TextStyle(font: font),
              ),
            ),
        ],
      ),
    );
  return await document.save();
}

/// PDF ledger export (English labels, same rationale as the statement PDF).
Future<Uint8List> buildLedgerPdf({
  required String gamiyaName,
  required List<LedgerRow> rows,
}) async {
  final font = await _loadPdfFont('assets/fonts/Tajawal-Regular.ttf');
  final boldFont = await _loadPdfFont('assets/fonts/Tajawal-Bold.ttf');
  final document = pw.Document(title: 'Gamiya ledger')
    ..addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Text(
            'Gamiya ledger - $gamiyaName',
            style: pw.TextStyle(
              font: boldFont,
              fontSize: 18,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 12),
          for (final row in rows)
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 4),
              child: pw.Text(
                'Round ${row.roundNumber} · '
                '${row.dueDate.toIso8601String().substring(0, 10)} · '
                '${row.payerName} -> ${row.recipientName} · '
                '${row.amount} piasters · ${row.status}',
                style: pw.TextStyle(font: font),
              ),
            ),
        ],
      ),
    );
  return await document.save();
}
