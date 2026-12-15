import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gamiya/core/errors/app_error.dart';
import 'package:gamiya/features/auth/domain/auth_repository.dart';
import 'package:gamiya/features/auth/domain/auth_user.dart';
import 'package:gamiya/features/auth/presentation/auth_controller.dart';
import 'package:gamiya/features/gamiyas/domain/gamiya.dart';
import 'package:gamiya/features/gamiyas/domain/gamiya_repository.dart';
import 'package:gamiya/features/gamiyas/presentation/gamiya_providers.dart';
import 'package:gamiya/features/transparency/domain/activity_feed_item.dart';
import 'package:gamiya/features/transparency/domain/ledger_csv.dart';
import 'package:gamiya/features/transparency/domain/ledger_row.dart';
import 'package:gamiya/features/transparency/domain/member_statement_row.dart';
import 'package:gamiya/features/transparency/domain/transparency_repository.dart';
import 'package:gamiya/features/transparency/presentation/activity_feed_screen.dart';
import 'package:gamiya/features/transparency/presentation/export_builders.dart';
import 'package:gamiya/features/transparency/presentation/statement_screen.dart';
import 'package:gamiya/features/transparency/presentation/transparency_providers.dart';
import 'package:gamiya/l10n/generated/app_localizations.dart';
import 'package:gamiya/l10n/generated/app_localizations_en.dart';
import 'package:material_ui/material_ui.dart';

const _gamiyaId = 'group-id';
const _userId = 'user-id';

final _group = Gamiya(
  id: _gamiyaId,
  name: 'Test group',
  organizerId: _userId,
  contributionAmount: 12550,
  frequency: 'monthly',
  startDate: DateTime(2027, 1, 15),
  payoutOrderMode: 'manual',
  maxMembers: 3,
  status: 'active',
);

ActivityFeedItem _event(int n) => ActivityFeedItem(
  id: 'event-$n',
  gamiyaId: _gamiyaId,
  actorId: _userId,
  actorName: 'Organizer',
  eventType: 'contribution_confirmed',
  payload: const {},
  createdAt: DateTime(2027, 1, 15).subtract(Duration(minutes: n)),
);

final class _FakeTransparencyRepository implements TransparencyRepository {
  new({
    this.pages = const [],
    this.statementRows = const [],
    this.throwOnSecondPage = false,
  }) : ledgerRows = const [];

  final List<List<ActivityFeedItem>> pages;
  final List<MemberStatementRow> statementRows;
  final List<LedgerRow> ledgerRows;
  final bool throwOnSecondPage;
  int _pageIndex = 0;

  @override
  Future<List<ActivityFeedItem>> fetchFeedPage(
    String gamiyaId, {
    DateTime? cursorCreatedAt,
    String? cursorId,
    int limit = 30,
  }) async {
    if (throwOnSecondPage && _pageIndex == 1) {
      _pageIndex++;
      throw const NetworkError();
    }
    if (_pageIndex >= pages.length) return const [];
    return pages[_pageIndex++];
  }

  @override
  Future<List<MemberStatementRow>> statement(String gamiyaId) async =>
      statementRows;

  @override
  Future<List<LedgerRow>> ledgerExport(String gamiyaId) async => ledgerRows;
}

final class _FakeGamiyaRepository implements GamiyaRepository {
  @override
  Future<List<Gamiya>> listMyGamiyas() async => [_group];

  @override
  Future<Gamiya> getGamiya(String gamiyaId) async => _group;

  @override
  Stream<List<GamiyaMember>> watchMembers(String gamiyaId) =>
      const Stream.empty();

  @override
  Future<List<GamiyaRound>> getSchedule(String gamiyaId) async => const [];

  @override
  Stream<List<GamiyaRound>> watchSchedule(String gamiyaId) =>
      Stream.value(const []);

  @override
  Future<String> createGamiya(GamiyaDraftInput input) async => _group.id;

  @override
  Future<String> createInvite(String gamiyaId) async => 'AB12CD34';

  @override
  Future<String> joinGamiya(String code) async => _group.id;

  @override
  Future<void> leaveGamiya(String gamiyaId) async {}

  @override
  Future<void> removeMember(String gamiyaId, String userId) async {}

  @override
  Future<void> cancelGamiya(String gamiyaId) async {}

  @override
  Future<void> reorderPayout(String gamiyaId, List<String> userIds) async {}

  @override
  Future<void> startGamiya(String gamiyaId) async {}
}

final class _FakeAuthRepository implements AuthRepository {
  new([this.userId = _userId]);
  final String userId;

  @override
  AuthUser? get currentUser => AuthUser(id: userId);

  @override
  Stream<AuthUser?> get authChanges => const Stream.empty();

  @override
  Future<void> signIn({
    required String email,
    required String password,
  }) async {}

  @override
  Future<void> signOut() async {}

  @override
  Future<void> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {}

  @override
  Future<void> handleDeepLink(Uri uri) async {}

  @override
  Future<void> resetPassword(String email) async {}

  @override
  Stream<bool> get passwordRecoveryChanges async* {
    yield false;
  }

  @override
  Future<void> updatePassword(String password) async {}
}

Future<void> _pump(
  WidgetTester tester, {
  required Widget home,
  required TransparencyRepository repository,
  Locale locale = const Locale('en'),
  String userId = _userId,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        transparencyRepositoryProvider.overrideWithValue(repository),
        gamiyaRepositoryProvider.overrideWithValue(_FakeGamiyaRepository()),
        authRepositoryProvider.overrideWithValue(_FakeAuthRepository(userId)),
      ],
      child: MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: home,
      ),
    ),
  );
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('feed paginates on scroll without duplicates', (tester) async {
    final firstPage = [for (var i = 0; i < 30; i++) _event(i)];
    final secondPage = [_event(30), _event(31)];
    await _pump(
      tester,
      home: const ActivityFeedScreen(gamiyaId: _gamiyaId),
      repository: _FakeTransparencyRepository(pages: [firstPage, secondPage]),
    );

    expect(find.byKey(const Key('activity-event-0')), findsOneWidget);
    expect(find.byKey(const Key('activity-event-30')), findsNothing);

    await tester.fling(find.byType(ListView), const Offset(0, -1200), 3000);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.byKey(const Key('activity-event-30')), findsOneWidget);
    expect(find.byKey(const Key('activity-event-31')), findsOneWidget);
  });

  testWidgets('statement renders totals and organizer export actions', (
    tester,
  ) async {
    await _pump(
      tester,
      home: const StatementScreen(gamiyaId: _gamiyaId),
      repository: _FakeTransparencyRepository(
        statementRows: [
          MemberStatementRow(
            userId: _userId,
            displayName: 'Organizer',
            role: 'organizer',
            paidCount: 1,
            paidAmount: 12550,
            pendingCount: 2,
            pendingAmount: 25100,
            toReceiveCount: 1,
            toReceiveAmount: 12550,
            nextReceiveDue: DateTime(2027, 2, 15),
          ),
        ],
      ),
    );

    expect(find.text('Organizer'), findsWidgets);
    expect(find.textContaining('EGP 125.50'), findsWidgets);
    expect(find.byKey(const Key('statement-share')), findsOneWidget);
    expect(find.byKey(const Key('export-csv')), findsOneWidget);
    expect(find.byKey(const Key('export-pdf')), findsOneWidget);
  });

  test('ledger CSV snapshot format is stable', () {
    final csv = buildLedgerCsv([
      LedgerRow(
        roundNumber: 1,
        dueDate: DateTime(2027, 1, 15),
        payerId: 'p1',
        payerName: 'Doe, Jane',
        recipientId: 'r1',
        recipientName: 'Alex "A"',
        amount: 12550,
        status: 'confirmed',
        claimedAt: DateTime.utc(2027, 1, 10, 9),
        confirmedAt: DateTime.utc(2027, 1, 11, 9),
      ),
    ]);

    const headerA = 'round_number,due_date,payer_name,recipient_name,';
    const headerB = 'amount_piasters,status,claimed_at,confirmed_at';
    const rowA = '1,2027-01-15,"Doe, Jane","Alex ""A""",12550,confirmed,';
    const rowB = '2027-01-10T09:00:00.000Z,2027-01-11T09:00:00.000Z';
    final expected = [headerA + headerB, rowA + rowB].join('\n');
    expect(csv, '$expected\n');
  });

  test('statement PDF builds a valid document', () async {
    final bytes = await buildStatementPdf(
      gamiyaName: 'Test group',
      rows: const [
        MemberStatementRow(
          userId: _userId,
          displayName: 'Organizer',
          role: 'organizer',
          paidCount: 1,
          paidAmount: 12550,
          pendingCount: 0,
          pendingAmount: 0,
          toReceiveCount: 1,
          toReceiveAmount: 12550,
        ),
      ],
    );

    expect(bytes.length, greaterThan(100));
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });

  testWidgets('feed keeps loaded items and offers retry after a page error', (
    tester,
  ) async {
    final firstPage = [for (var i = 0; i < 30; i++) _event(i)];
    await _pump(
      tester,
      home: const ActivityFeedScreen(gamiyaId: _gamiyaId),
      repository: _FakeTransparencyRepository(
        pages: [firstPage],
        throwOnSecondPage: true,
      ),
    );

    expect(find.byKey(const Key('activity-event-0')), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, -4000));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.byKey(const Key('activity-load-more-retry')), findsOneWidget);
  });

  testWidgets(
    'statement and feed render in Arabic RTL without export for members',
    (tester) async {
      await _pump(
        tester,
        locale: const Locale('ar'),
        userId: 'someone-else',
        home: const StatementScreen(gamiyaId: _gamiyaId),
        repository: _FakeTransparencyRepository(
          statementRows: [
            const MemberStatementRow(
              userId: 'someone-else',
              displayName: 'عضو',
              role: 'member',
              paidCount: 0,
              paidAmount: 0,
              pendingCount: 3,
              pendingAmount: 37650,
              toReceiveCount: 0,
              toReceiveAmount: 0,
            ),
          ],
        ),
      );

      expect(find.text('كشف الحساب'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.text('كشف الحساب'))),
        TextDirection.rtl,
      );
      expect(find.byKey(const Key('export-csv')), findsNothing);
      expect(find.byKey(const Key('statement-share')), findsOneWidget);
    },
  );

  test('ledger CSV neutralizes formula-leading and CR fields', () {
    final csv = buildLedgerCsv([
      LedgerRow(
        roundNumber: 1,
        dueDate: DateTime(2027, 1, 15),
        payerId: 'p1',
        payerName: '=HYPERLINK("http://bad")',
        recipientId: 'r1',
        recipientName: 'Alex\rBob',
        amount: 100,
        status: 'pending',
      ),
    ]);

    expect(csv, contains("'=HYPERLINK"));
    expect(csv, contains('"Alex\rBob"'));
  });

  test('statement summary text lists localized totals', () {
    final summary = buildStatementSummaryText(
      l10n: _enL10n(),
      gamiyaName: 'Savings Circle',
      rows: const [
        MemberStatementRow(
          userId: _userId,
          displayName: 'Organizer',
          role: 'organizer',
          paidCount: 1,
          paidAmount: 12550,
          pendingCount: 2,
          pendingAmount: 25100,
          toReceiveCount: 1,
          toReceiveAmount: 12550,
        ),
      ],
    );

    expect(summary, contains('Savings Circle'));
    expect(summary, contains('Organizer'));
    expect(summary, contains('EGP 125.50'));
    expect(summary, contains('Paid'));
  });
}

AppLocalizations _enL10n() => AppLocalizationsEn();
