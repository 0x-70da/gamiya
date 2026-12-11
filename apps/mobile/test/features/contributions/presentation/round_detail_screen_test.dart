import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gamiya/core/errors/app_error.dart';
import 'package:gamiya/features/auth/domain/auth_repository.dart';
import 'package:gamiya/features/auth/domain/auth_user.dart';
import 'package:gamiya/features/auth/presentation/auth_controller.dart';
import 'package:gamiya/features/contributions/domain/contribution.dart';
import 'package:gamiya/features/contributions/domain/contribution_repository.dart';
import 'package:gamiya/features/contributions/presentation/contribution_providers.dart';
import 'package:gamiya/features/contributions/presentation/round_detail_screen.dart';
import 'package:gamiya/features/gamiyas/domain/gamiya.dart';
import 'package:gamiya/features/gamiyas/domain/gamiya_repository.dart';
import 'package:gamiya/features/gamiyas/presentation/gamiya_providers.dart';
import 'package:gamiya/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

const _organizerId = 'organizer-id';
const _memberId = 'member-id';

final _group = Gamiya(
  id: 'group-id',
  name: 'Test group',
  organizerId: _organizerId,
  contributionAmount: 12550,
  frequency: 'monthly',
  startDate: DateTime(2027, 1, 15),
  payoutOrderMode: 'manual',
  maxMembers: 3,
  status: 'active',
);

final _round = GamiyaRound(
  id: 'round-1',
  roundNumber: 1,
  recipientId: _organizerId,
  recipientName: 'Organizer',
  dueDate: DateTime(2027, 1, 15),
  status: 'active',
);

Contribution _contribution({
  required String status,
  String userId = _memberId,
  String memberName = 'Member Two',
  String? rejectReason,
  bool overdue = false,
}) => Contribution(
  id: 'contribution-1',
  gamiyaId: _group.id,
  roundId: _round.id,
  userId: userId,
  amount: 12550,
  status: status,
  dueDate: _round.dueDate,
  memberName: memberName,
  rejectReason: rejectReason,
  overdue: overdue,
);

final class _FakeContributionRepository implements ContributionRepository {
  new({this.items = const [], this.error});
  final List<Contribution> items;
  final AppError? error;
  String? claimedId;
  String? confirmedId;
  String? rejectedId;
  String? rejectReasonUsed;

  @override
  Stream<List<Contribution>> watchRound(String roundId) async* {
    // async* so provider invalidation can resubscribe after a mutation, and
    // errors surface through the stream like the real repository.
    if (error case final failure?) {
      throw failure;
    }
    yield items;
  }

  @override
  Future<List<Contribution>> myDues() async => const [];

  @override
  Future<void> claim(String contributionId) async => claimedId = contributionId;

  @override
  Future<void> confirm(String contributionId) async =>
      confirmedId = contributionId;

  @override
  Future<void> reject(String contributionId, String reason) async {
    rejectedId = contributionId;
    rejectReasonUsed = reason;
  }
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
  Future<List<GamiyaRound>> getSchedule(String gamiyaId) async => [_round];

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
  new(this.currentUserId);
  final String currentUserId;

  @override
  AuthUser? get currentUser => AuthUser(id: currentUserId);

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
}

Future<void> _pumpRound(
  WidgetTester tester, {
  required Locale locale,
  required String currentUserId,
  required _FakeContributionRepository contributions,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      // Riverpod 3 retries failed providers with backoff; surface errors
      // immediately in tests instead of waiting out the retry schedule.
      retry: (_, _) => null,
      overrides: [
        contributionRepositoryProvider.overrideWithValue(contributions),
        gamiyaRepositoryProvider.overrideWithValue(_FakeGamiyaRepository()),
        authRepositoryProvider.overrideWithValue(
          _FakeAuthRepository(currentUserId),
        ),
      ],
      child: MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: const RoundDetailScreen(
          gamiyaId: 'group-id',
          roundId: 'round-1',
          roundNumber: 1,
        ),
      ),
    ),
  );
  // Bounded pumps instead of pumpAndSettle: a progress indicator can stay
  // animating while providers resolve, which would time out settle.
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('member claims a pending contribution in Arabic RTL', (
    tester,
  ) async {
    final fake = _FakeContributionRepository(
      items: [_contribution(status: 'pending')],
    );
    await _pumpRound(
      tester,
      locale: const Locale('ar'),
      currentUserId: _memberId,
      contributions: fake,
    );

    expect(find.text('أعلنت الدفع'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('أعلنت الدفع'))),
      TextDirection.rtl,
    );

    await tester.tap(find.text('أعلنت الدفع'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(fake.claimedId, 'contribution-1');
    expect(find.text('مُعلنة'), findsOneWidget);
  });

  testWidgets('organizer confirms a claimed contribution in English', (
    tester,
  ) async {
    final fake = _FakeContributionRepository(
      items: [_contribution(status: 'claimed')],
    );
    await _pumpRound(
      tester,
      locale: const Locale('en'),
      currentUserId: _organizerId,
      contributions: fake,
    );

    expect(find.text('Confirm receipt'), findsOneWidget);
    await tester.tap(find.text('Confirm receipt'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(fake.confirmedId, 'contribution-1');
    expect(find.text('Confirmed'), findsOneWidget);
  });

  testWidgets('shows overdue styling and the rejection reason', (tester) async {
    final fake = _FakeContributionRepository(
      items: [
        _contribution(
          status: 'pending',
          rejectReason: 'لم نستلم المبلغ',
          overdue: true,
        ),
      ],
    );
    await _pumpRound(
      tester,
      locale: const Locale('ar'),
      currentUserId: _memberId,
      contributions: fake,
    );

    expect(find.text('متأخرة'), findsOneWidget);
    expect(find.textContaining('لم نستلم المبلغ'), findsOneWidget);
    expect(find.text('مرفوضة'), findsOneWidget);
  });

  testWidgets('shows a localized load error with retry', (tester) async {
    final fake = _FakeContributionRepository(error: const NetworkError());
    await _pumpRound(
      tester,
      locale: const Locale('ar'),
      currentUserId: _memberId,
      contributions: fake,
    );

    expect(
      find.text('لا يوجد اتصال بالإنترنت. تحقق من الشبكة ثم أعد المحاولة.'),
      findsOneWidget,
    );
    expect(find.text('إعادة المحاولة'), findsOneWidget);
  });
}
