import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gamiya/bootstrap.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('registers, signs out, and signs back in', (tester) async {
    final app = await createGamiyaApp();
    await tester.pumpWidget(ProviderScope(child: app));
    await tester.pumpAndSettle();

    if (find.byKey(const Key('home-sign-out')).evaluate().isNotEmpty) {
      await tester.tap(find.byKey(const Key('home-sign-out')));
      await tester.pumpAndSettle();
    }
    expect(find.byKey(const Key('login-submit')), findsOneWidget);
    await tester.tap(find.text('إنشاء حساب جديد'));
    await tester.pumpAndSettle();

    final email = 'mvp1-${DateTime.now().microsecondsSinceEpoch}@example.com';
    const password = 'gamiya-test-password';
    await tester.enterText(find.byKey(const Key('register-name')), 'Test User');
    await tester.enterText(find.byKey(const Key('register-email')), email);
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

    expect(find.text('أهلاً بك في جمعية'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('جمعية'))),
      TextDirection.rtl,
    );

    await tester.tap(find.byTooltip('تسجيل الخروج'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('login-submit')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('login-email')), email);
    await tester.enterText(find.byKey(const Key('login-password')), password);
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    expect(find.text('أهلاً بك في جمعية'), findsOneWidget);
    expect(find.text('متصل بالخادم'), findsOneWidget);
  });
}
