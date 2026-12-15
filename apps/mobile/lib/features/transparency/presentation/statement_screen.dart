import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gamiya/core/errors/app_error.dart';
import 'package:gamiya/core/errors/app_error_localizer.dart';
import 'package:gamiya/core/errors/app_error_mapper.dart';
import 'package:gamiya/features/auth/presentation/auth_controller.dart';
import 'package:gamiya/features/gamiyas/domain/money.dart';
import 'package:gamiya/features/gamiyas/presentation/gamiya_providers.dart';
import 'package:gamiya/features/transparency/domain/ledger_csv.dart';
import 'package:gamiya/features/transparency/domain/member_statement_row.dart';
import 'package:gamiya/features/transparency/presentation/export_builders.dart';
import 'package:gamiya/features/transparency/presentation/transparency_providers.dart';
import 'package:gamiya/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

/// Per-member statement totals with share/export actions.
class StatementScreen extends ConsumerWidget {
  const new({required this.gamiyaId, super.key});

  final String gamiyaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final statement = ref.watch(memberStatementProvider(gamiyaId));
    final gamiya = ref.watch(gamiyaByIdProvider(gamiyaId));
    final userId =
        ref.watch(authControllerProvider).value?.id ??
        ref.read(authRepositoryProvider).currentUser?.id;
    final isOrganizer =
        userId != null && userId == gamiya.asData?.value.organizerId;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.statementTitle)),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(memberStatementProvider(gamiyaId));
            await ref.read(memberStatementProvider(gamiyaId).future);
          },
          child: statement.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const Icon(Icons.error_outline, size: 48),
                      const SizedBox(height: 12),
                      Text(
                        error is AppError
                            ? error.localizedMessage(l10n)
                            : l10n.gamiyaLoadError,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: () =>
                            ref.invalidate(memberStatementProvider(gamiyaId)),
                        icon: const Icon(Icons.refresh),
                        label: Text(l10n.retry),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            data: (rows) => ListView(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 24),
              children: [
                for (final row in rows) ...[
                  _StatementCard(
                    row: row,
                    l10n: l10n,
                    isCurrentUser: row.userId == userId,
                  ),
                  const SizedBox(height: 8),
                ],
                const SizedBox(height: 8),
                FilledButton.icon(
                  key: const Key('statement-share'),
                  onPressed: () async {
                    try {
                      final name = gamiya.asData?.value.name ?? '';
                      await SharePlus.instance.share(
                        ShareParams(
                          text: buildStatementSummaryText(
                            l10n: l10n,
                            gamiyaName: name,
                            rows: rows,
                          ),
                        ),
                      );
                    } on Object catch (error) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              mapException(error).localizedMessage(l10n),
                            ),
                          ),
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.share_outlined),
                  label: Text(l10n.statementShareAction),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const Key('statement-share-pdf'),
                  onPressed: () async {
                    try {
                      final name = gamiya.asData?.value.name ?? '';
                      final bytes = await buildStatementPdf(
                        gamiyaName: name,
                        rows: rows,
                      );
                      await SharePlus.instance.share(
                        ShareParams(
                          files: [
                            XFile.fromData(
                              bytes,
                              name: 'gamiya-statement.pdf',
                              mimeType: 'application/pdf',
                            ),
                          ],
                        ),
                      );
                    } on Object catch (error) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              mapException(error).localizedMessage(l10n),
                            ),
                          ),
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: Text(l10n.statementSharePdfAction),
                ),
                if (isOrganizer) ...[
                  const SizedBox(height: 24),
                  Text(
                    l10n.exportSectionTitle,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    key: const Key('export-csv'),
                    onPressed: () => _exportCsv(context, ref, l10n),
                    icon: const Icon(Icons.table_view_outlined),
                    label: Text(l10n.exportCsvAction),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    key: const Key('export-pdf'),
                    onPressed: () => _exportPdf(context, ref, l10n),
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: Text(l10n.exportPdfAction),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _exportCsv(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    try {
      final rows = await ref.read(ledgerExportProvider(gamiyaId).future);
      final bytes = utf8.encode(buildLedgerCsv(rows));
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              bytes,
              name: 'gamiya-ledger.csv',
              mimeType: 'text/csv',
            ),
          ],
        ),
      );
    } on Object catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(mapException(error).localizedMessage(l10n))),
        );
      }
    }
  }

  Future<void> _exportPdf(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    try {
      final rows = await ref.read(ledgerExportProvider(gamiyaId).future);
      final name =
          ref.read(gamiyaByIdProvider(gamiyaId)).asData?.value.name ?? '';
      final bytes = await buildLedgerPdf(gamiyaName: name, rows: rows);
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              bytes,
              name: 'gamiya-ledger.pdf',
              mimeType: 'application/pdf',
            ),
          ],
        ),
      );
    } on Object catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(mapException(error).localizedMessage(l10n))),
        );
      }
    }
  }
}

class _StatementCard extends StatelessWidget {
  const new({
    required this.row,
    required this.l10n,
    required this.isCurrentUser,
  });

  final MemberStatementRow row;
  final AppLocalizations l10n;
  final bool isCurrentUser;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final nextDue = row.nextReceiveDue == null
        ? '—'
        : MaterialLocalizations.of(context)
              .formatMediumDate(row.nextReceiveDue!);
    return Card(
      color: isCurrentUser ? theme.colorScheme.primaryContainer : null,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    row.displayName,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                Chip(
                  label: Text(
                    row.role == 'organizer'
                        ? l10n.organizerRole
                        : l10n.memberRole,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${l10n.statementPaidLabel}: '
              '${formatPiasters(row.paidAmount, l10n.localeName)} '
              '(${row.paidCount})',
            ),
            Text(
              '${l10n.statementPendingLabel}: '
              '${formatPiasters(row.pendingAmount, l10n.localeName)} '
              '(${row.pendingCount})',
            ),
            Text(
              '${l10n.statementToReceiveLabel}: '
              '${formatPiasters(row.toReceiveAmount, l10n.localeName)} '
              '(${row.toReceiveCount})',
            ),
            if (row.toReceiveCount > 0)
              Text('${l10n.statementNextDueLabel}: $nextDue'),
          ],
        ),
      ),
    );
  }
}
