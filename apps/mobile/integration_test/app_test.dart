import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gamiya/bootstrap.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('app launches, shows the home screen and reaches the backend', (
    tester,
  ) async {
    final app = await createGamiyaApp();
    await tester.pumpWidget(ProviderScope(child: app));
    await tester.pumpAndSettle();

    // Arabic is the fixed MVP 0 locale.
    expect(find.text('جمعية'), findsOneWidget);
    expect(find.text('أهلاً بك في جمعية'), findsOneWidget);
    expect(find.text('متصل بالخادم'), findsOneWidget);

    // The whole tree must be RTL for the default Arabic locale.
    final direction = Directionality.of(tester.element(find.text('جمعية')));
    expect(direction, TextDirection.rtl);
  });
}
