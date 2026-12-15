import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gamiya/app.dart';
import 'package:gamiya/core/errors/app_error.dart';
import 'package:gamiya/core/theme/theme_preference_provider.dart';
import 'package:gamiya/features/auth/domain/auth_repository.dart';
import 'package:gamiya/features/auth/domain/auth_user.dart';
import 'package:gamiya/features/auth/presentation/auth_controller.dart';
import 'package:gamiya/features/gamiyas/domain/gamiya.dart';
import 'package:gamiya/features/gamiyas/domain/gamiya_repository.dart';
import 'package:gamiya/features/gamiyas/presentation/gamiya_providers.dart';
import 'package:gamiya/features/profile/domain/profile_repository.dart';
import 'package:gamiya/features/profile/domain/user_profile.dart';
import 'package:gamiya/features/profile/presentation/profile_controller.dart';
import 'package:material_ui/material_ui.dart';

final class _FakeGamiyaRepository implements GamiyaRepository {
  new({this.gamiyas = const [], this.membersStream, this.joinError});

  final List<Gamiya> gamiyas;
  final Stream<List<GamiyaMember>> Function()? membersStream;
  final AppError? joinError;
  GamiyaDraftInput? createdInput;
  String? joinedCode;
  bool started = false;
  bool payoutSaved = false;
  List<String> savedOrder = [];

  @override
  Future<List<Gamiya>> listMyGamiyas() async => gamiyas;

  @override
  Future<Gamiya> getGamiya(String gamiyaId) async =>
      started ? _activeGroup : _group;

  @override
  Stream<List<GamiyaMember>> watchMembers(String gamiyaId) =>
      membersStream?.call() ?? Stream.value([_organizer]);

  @override
  Future<List<GamiyaRound>> getSchedule(String gamiyaId) async => _schedule;

  @override
  Stream<List<GamiyaRound>> watchSchedule(String gamiyaId) =>
      Stream.value(_schedule);

  @override
  Future<String> createGamiya(GamiyaDraftInput input) async {
    createdInput = input;
    return _group.id;
  }

  @override
  Future<String> createInvite(String gamiyaId) async => 'AB12CD34';

  @override
  Future<String> joinGamiya(String code) async {
    if (joinError != null) throw joinError!;
    joinedCode = code.trim().toUpperCase();
    return _group.id;
  }

  @override
  Future<void> leaveGamiya(String gamiyaId) async {}

  @override
  Future<void> removeMember(String gamiyaId, String userId) async {}

  @override
  Future<void> cancelGamiya(String gamiyaId) async {}

  @override
  Future<void> reorderPayout(String gamiyaId, List<String> userIds) async {
    payoutSaved = true;
    savedOrder = [...userIds];
  }

  @override
  Future<void> startGamiya(String gamiyaId) async {
    started = true;
  }
}

final _group = Gamiya(
  id: 'group-id',
  name: 'Test group',
  organizerId: 'organizer-id',
  contributionAmount: 12550,
  frequency: 'monthly',
  startDate: DateTime(2027, 1, 15),
  payoutOrderMode: 'manual',
  maxMembers: 3,
  status: 'draft',
);

final _activeGroup = Gamiya(
  id: _group.id,
  name: _group.name,
  organizerId: _group.organizerId,
  contributionAmount: _group.contributionAmount,
  frequency: _group.frequency,
  startDate: _group.startDate,
  payoutOrderMode: _group.payoutOrderMode,
  maxMembers: _group.maxMembers,
  status: 'active',
);

final _organizer = GamiyaMember(
  userId: 'organizer-id',
  displayName: 'Organizer',
  role: 'organizer',
  joinedAt: DateTime(2026, 12),
);

final _member = GamiyaMember(
  userId: 'member-id',
  displayName: 'Member Two',
  role: 'member',
  joinedAt: DateTime(2026, 12, 2),
);

final _thirdMember = GamiyaMember(
  userId: 'member-third-id',
  displayName: 'Member Three',
  role: 'member',
  joinedAt: DateTime(2026, 12, 3),
);

final _schedule = [
  GamiyaRound(
    id: 'round-1',
    roundNumber: 1,
    recipientId: _organizer.userId,
    recipientName: _organizer.displayName,
    dueDate: DateTime(2027, 1, 15),
    status: 'active',
  ),
  GamiyaRound(
    id: 'round-2',
    roundNumber: 2,
    recipientId: _member.userId,
    recipientName: _member.displayName,
    dueDate: DateTime(2027, 2, 15),
    status: 'upcoming',
  ),
  GamiyaRound(
    id: 'round-3',
    roundNumber: 3,
    recipientId: _thirdMember.userId,
    recipientName: _thirdMember.displayName,
    dueDate: DateTime(2027, 3, 15),
    status: 'upcoming',
  ),
];

final class _FakeAuthRepository implements AuthRepository {
  @override
  AuthUser? get currentUser => const AuthUser(id: 'organizer-id');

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
  Future<void> handleDeepLink(Uri uri) async {}

  @override
  Future<void> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {}

  @override
  Future<void> resetPassword(String email) async {}

  @override
  Stream<bool> get passwordRecoveryChanges async* {
    yield false;
  }

  @override
  Future<void> updatePassword(String password) async {}
}

final class _FakeProfileRepository implements ProfileRepository {
  const new();

  @override
  Future<UserProfile> getCurrentProfile() async => const UserProfile(
    id: 'organizer-id',
    displayName: 'Organizer',
    locale: 'ar',
  );

  @override
  Future<UserProfile> updateCurrentProfile({
    required String displayName,
    required String? phone,
    required String locale,
  }) async => UserProfile(
    id: 'organizer-id',
    displayName: displayName,
    phone: phone,
    locale: locale,
  );

  @override
  Future<Map<String, dynamic>> exportMyData() async => const {};

  @override
  Future<void> deleteAccount() async {}
}

final class _FakeThemeRepository implements ThemePreferenceRepository {
  @override
  Future<ThemeMode> load() async => ThemeMode.system;

  @override
  Future<void> save(ThemeMode mode) async {}
}

Future<void> _pumpApp(
  WidgetTester tester, {
  required Locale locale,
  required _FakeGamiyaRepository repository,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        gamiyaRepositoryProvider.overrideWithValue(repository),
        authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
        profileRepositoryProvider.overrideWithValue(
          const _FakeProfileRepository(),
        ),
        themePreferenceRepositoryProvider.overrideWithValue(
          _FakeThemeRepository(),
        ),
      ],
      child: GamiyaApp(locale: locale),
    ),
  );
}

void main() {
  testWidgets('creates a gamiya through all four wizard steps', (tester) async {
    final repository = _FakeGamiyaRepository();
    await _pumpApp(tester, locale: const Locale('en'), repository: repository);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('create-gamiya')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('create-name')), 'My group');
    await tester.tap(find.byKey(const Key('create-next')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('create-step-1')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('create-amount')), '125.50');
    await tester.tap(find.byKey(const Key('create-next')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('create-step-2')), findsOneWidget);

    await tester.tap(find.byKey(const Key('create-next')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('create-step-3')), findsOneWidget);
    expect(find.text('My group'), findsOneWidget);
    expect(find.textContaining('EGP 125.50'), findsOneWidget);

    await tester.tap(find.byKey(const Key('create-submit')));
    await tester.pumpAndSettle();
    expect(repository.createdInput?.name, 'My group');
    expect(repository.createdInput?.contributionAmount, 12550);
    expect(find.text('Test group'), findsOneWidget);
    expect(find.text('Organizer'), findsWidgets);
  });

  testWidgets('validates a blank Arabic group name in RTL', (tester) async {
    await _pumpApp(
      tester,
      locale: const Locale('ar'),
      repository: _FakeGamiyaRepository(),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('create-gamiya')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('create-next')));
    await tester.pumpAndSettle();

    expect(find.text('أدخل اسماً من حرف إلى ٨٠ حرفاً.'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byKey(const Key('create-name')))),
      TextDirection.rtl,
    );
  });

  testWidgets('joins with a normalized invite code and shows the group', (
    tester,
  ) async {
    final repository = _FakeGamiyaRepository();
    await _pumpApp(tester, locale: const Locale('en'), repository: repository);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('join-gamiya')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('join-code')), ' ab12cd34 ');
    await tester.tap(find.byKey(const Key('join-submit')));
    await tester.pumpAndSettle();

    expect(repository.joinedCode, 'AB12CD34');
    expect(find.text('Test group'), findsOneWidget);
    expect(find.text('Members'), findsOneWidget);
  });

  testWidgets(
    'updates the member list from the realtime stream and opens invite',
    (tester) async {
      var cancelled = false;
      late StreamController<List<GamiyaMember>> members;
      members = StreamController<List<GamiyaMember>>(
        onCancel: () => cancelled = true,
      );
      addTearDown(members.close);
      final repository = _FakeGamiyaRepository(
        gamiyas: [_group],
        membersStream: () => members.stream,
      );
      await _pumpApp(
        tester,
        locale: const Locale('ar'),
        repository: repository,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('gamiya-group-id')));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump();

      members.add([_organizer]);
      await tester.pump();
      expect(find.text('المنظّم'), findsOneWidget);
      members.add([_organizer, _member]);
      await tester.pump();
      expect(find.text('Member Two'), findsOneWidget);

      await tester.tap(find.byKey(const Key('gamiya-create-invite')));
      await tester.pumpAndSettle();
      expect(find.text('AB12CD34'), findsOneWidget);
      expect(find.byKey(const Key('share-invite')), findsOneWidget);

      await tester.tap(find.byKey(const Key('invite-dialog-close')));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
      expect(cancelled, isTrue);
    },
  );

  testWidgets('maps an invalid invite code to localized guidance', (
    tester,
  ) async {
    final repository = _FakeGamiyaRepository(
      joinError: const ValidationError(code: 'INVALID_INVITE'),
    );
    await _pumpApp(tester, locale: const Locale('en'), repository: repository);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('join-gamiya')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('join-code')), 'ZZZZZZZZ');
    await tester.tap(find.byKey(const Key('join-submit')));
    await tester.pumpAndSettle();

    expect(
      find.text('This invite code is invalid, expired, or revoked.'),
      findsOneWidget,
    );
  });

  for (final locale in [const Locale('ar'), const Locale('en')]) {
    testWidgets(
      'saves payout order and starts the schedule (${locale.languageCode})',
      (tester) async {
        final repository = _FakeGamiyaRepository(
          gamiyas: [_group],
          membersStream: () =>
              Stream.value([_organizer, _member, _thirdMember]),
        );
        await _pumpApp(tester, locale: locale, repository: repository);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('gamiya-group-id')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('gamiya-open-schedule')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('gamiya-save-payout-order')),
          findsOneWidget,
        );
        expect(
          tester
              .widget<FilledButton>(find.byKey(const Key('gamiya-start')))
              .onPressed,
          isNull,
        );
        if (locale.languageCode == 'ar') {
          expect(
            Directionality.of(
              tester.element(
                find.text('رتّب الأعضاء بالسحب لتحديد من يستلم المبلغ أولاً.'),
              ),
            ),
            TextDirection.rtl,
          );
        } else {
          expect(
            Directionality.of(
              tester.element(
                find.text('Drag members to choose who receives the pot first.'),
              ),
            ),
            TextDirection.ltr,
          );
        }

        await tester.tap(find.byKey(const Key('gamiya-save-payout-order')));
        await tester.pumpAndSettle();
        expect(repository.payoutSaved, isTrue);
        expect(repository.savedOrder, [
          'organizer-id',
          'member-id',
          'member-third-id',
        ]);
        expect(
          tester
              .widget<FilledButton>(find.byKey(const Key('gamiya-start')))
              .onPressed,
          isNotNull,
        );

        await tester.tap(find.byKey(const Key('gamiya-start')));
        await tester.pumpAndSettle();
        expect(
          find.textContaining(
            locale.languageCode == 'ar'
                ? 'قفل قائمة الأعضاء'
                : 'locks the member list',
          ),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('gamiya-start-confirm')));
        await tester.pumpAndSettle();

        expect(repository.started, isTrue);
        expect(
          find.textContaining(
            locale.languageCode == 'ar' ? 'الجولة 1' : 'Round 1',
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            locale.languageCode == 'ar'
                ? 'ترتيب الاستلام المحفوظ'
                : 'Saved payout order',
          ),
          findsOneWidget,
        );
        await tester.tap(find.byIcon(Icons.arrow_back));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('gamiya-current-round')), findsOneWidget);
      },
    );
  }
}
