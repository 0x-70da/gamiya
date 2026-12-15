import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gamiya/bootstrap.dart';
import 'package:gamiya/core/config/app_config.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('organizer creates a gamiya and a second user joins live', (
    tester,
  ) async {
    final app = await createGamiyaApp();
    await tester.pumpWidget(ProviderScope(child: app));
    await tester.pumpAndSettle();

    if (find.byKey(const Key('home-sign-out')).evaluate().isNotEmpty) {
      await tester.tap(find.byKey(const Key('home-sign-out')));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('إنشاء حساب جديد'));
    await tester.pumpAndSettle();

    final suffix = DateTime.now().microsecondsSinceEpoch;
    final organizerEmail = 'mvp2-organizer-$suffix@example.com';
    const password = 'gamiya-test-password';
    await tester.enterText(
      find.byKey(const Key('register-name')),
      'MVP2 Organizer',
    );
    await tester.enterText(
      find.byKey(const Key('register-email')),
      organizerEmail,
    );
    await tester.enterText(
      find.byKey(const Key('register-password')),
      password,
    );
    await tester.enterText(
      find.byKey(const Key('register-confirm-password')),
      password,
    );
    await tester.ensureVisible(find.byKey(const Key('register-submit')));
    await tester.tap(find.byKey(const Key('register-submit')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('create-gamiya')), findsOneWidget);
    await tester.tap(find.byKey(const Key('create-gamiya')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('create-name')),
      'MVP2 live test',
    );
    await tester.tap(find.byKey(const Key('create-next')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('create-amount')), '100');
    await tester.tap(find.byKey(const Key('create-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('create-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('create-submit')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('gamiya-create-invite')));
    await tester.pumpAndSettle();
    final inviteCode = tester
        .widget<SelectableText>(find.byKey(const Key('invite-code')))
        .data!;
    expect(inviteCode, hasLength(8));
    await tester.tap(find.byKey(const Key('invite-dialog-close')));
    await tester.pumpAndSettle();

    // The second actor uses the ordinary public sign-up flow; this test never
    // places a service-role key in the app or test bundle.
    final config = AppConfig.fromEnvironment();
    final secondClient = SupabaseClient(
      config.supabaseUrl,
      config.publishableKey,
    );
    addTearDown(secondClient.dispose);
    final response = await secondClient.auth.signUp(
      email: 'mvp2-member-$suffix@example.com',
      password: password,
      data: const {'display_name': 'MVP2 Member'},
    );
    if (response.session == null) {
      throw StateError(
        'The Gamiya dev project must allow immediate email sign-in for this '
        'device flow; disable email confirmation for the dev project.',
      );
    }
    final gamiyaId = await secondClient.rpc<String>(
      'join_gamiya',
      params: {'p_code': inviteCode},
    );

    // Let the hosted Realtime event reach the organizer subscription.
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('MVP2 Member'), findsOneWidget);

    final thirdClient = SupabaseClient(
      config.supabaseUrl,
      config.publishableKey,
    );
    addTearDown(thirdClient.dispose);
    final thirdResponse = await thirdClient.auth.signUp(
      email: 'mvp3-member-$suffix@example.com',
      password: password,
      data: const {'display_name': 'MVP3 Member'},
    );
    if (thirdResponse.session == null) {
      throw StateError(
        'The Gamiya dev project must allow immediate email sign-in for this '
        'device flow; disable email confirmation for the dev project.',
      );
    }
    await thirdClient.rpc<String>(
      'join_gamiya',
      params: {'p_code': inviteCode},
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('MVP3 Member'), findsOneWidget);

    await tester.tap(find.byKey(const Key('gamiya-open-schedule')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('gamiya-save-payout-order')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('gamiya-start')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('gamiya-start-confirm')));
    await tester.pumpAndSettle();
    expect(find.textContaining('الجولة 1'), findsOneWidget);

    final memberSchedule = await secondClient
        .from('rounds')
        .select('id, round_number, recipient_id, due_date, status')
        .eq('gamiya_id', gamiyaId)
        .order('round_number');
    expect(memberSchedule, hasLength(3));
    final firstRoundId = memberSchedule.first['id'] as String;

    // MVP 4 flow: both members claim round 1 payment through their own
    // ordinary clients, then the organizer confirms in the app UI and the
    // round advances.
    final roundContributions = await secondClient
        .from('contributions')
        .select('id, user_id')
        .eq('round_id', firstRoundId);
    final memberContributionId =
        roundContributions.singleWhere(
              (row) => row['user_id'] == secondClient.auth.currentUser!.id,
            )['id']
            as String;
    final thirdContributionId =
        roundContributions.singleWhere(
              (row) => row['user_id'] == thirdClient.auth.currentUser!.id,
            )['id']
            as String;
    await secondClient.rpc<void>(
      'claim_contribution',
      params: {'p_contribution_id': memberContributionId},
    );
    await thirdClient.rpc<void>(
      'claim_contribution',
      params: {'p_contribution_id': thirdContributionId},
    );

    await tester.tap(find.byKey(Key('schedule-round-$firstRoundId')));
    await tester.pumpAndSettle();
    expect(find.text('تأكيد الاستلام'), findsWidgets);

    // The organizer claims their own round 1 contribution in the UI...
    await tester.tap(find.text('أعلنت الدفع'));
    await tester.pumpAndSettle();
    // ...then confirms every claimed contribution, advancing the round.
    var confirmButtons = find.text('تأكيد الاستلام');
    while (tester.widgetList(confirmButtons).isNotEmpty) {
      await tester.ensureVisible(confirmButtons.first);
      await tester.tap(confirmButtons.first);
      await tester.pumpAndSettle();
      confirmButtons = find.text('تأكيد الاستلام');
    }

    final advancedSchedule = await secondClient
        .from('rounds')
        .select('round_number, status')
        .eq('gamiya_id', gamiyaId)
        .order('round_number');
    expect(advancedSchedule.map((row) => row['status']), [
      'completed',
      'active',
      'upcoming',
    ]);

    // MVP 5: the organizer's notification center shows the payment events
    // created by the triggers (claimed by members, own confirmation).
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home-notifications')));
    await tester.pumpAndSettle();
    expect(find.text('تم الإعلان عن دفع'), findsWidgets);
    expect(find.text('تم تأكيد الدفع'), findsWidgets);

    // MVP 6: back home, reopen the gamiya, then open the statement
    // (share/export actions) and the activity feed.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('gamiya-$gamiyaId')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('gamiya-open-statement')));
    await tester.pumpAndSettle();
    expect(find.text('كشف الحساب'), findsOneWidget);
    expect(find.byKey(const Key('statement-share')), findsOneWidget);
    expect(find.byKey(const Key('export-csv')), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('gamiya-open-activity')));
    await tester.pumpAndSettle();
    expect(find.text('سجل النشاط'), findsOneWidget);
    expect(find.text('بدأت الجمعية'), findsWidgets);

    // This group is deliberately started and cannot be cancelled. The device
    // integration uses normal sign-up flows, so it cannot carry the service
    // key needed for test-fixture deletion.
  });
}
