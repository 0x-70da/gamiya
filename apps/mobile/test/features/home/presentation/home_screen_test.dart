import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gamiya/app.dart';
import 'package:gamiya/core/errors/app_error.dart';
import 'package:gamiya/features/home/domain/backend_status_repository.dart';
import 'package:gamiya/features/home/presentation/backend_status_provider.dart';
import 'package:material_ui/material_ui.dart';

final class _FakeBackendStatusRepository implements BackendStatusRepository {
  new({this.error, this.pending = false});

  final AppError? error;
  final bool pending;

  @override
  Future<void> ping() async {
    if (pending) {
      // Never completes: used to assert the loading state.
      await Completer<void>().future;
    }
    if (error != null) {
      throw error!;
    }
  }
}

Future<void> _pumpHome(
  WidgetTester tester, {
  required Locale locale,
  required BackendStatusRepository repository,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        backendStatusRepositoryProvider.overrideWithValue(repository),
      ],
      child: GamiyaApp(locale: locale),
    ),
  );
}

void main() {
  testWidgets('renders Arabic home in RTL with a connected backend', (
    tester,
  ) async {
    await _pumpHome(
      tester,
      locale: const Locale('ar'),
      repository: _FakeBackendStatusRepository(),
    );
    await tester.pumpAndSettle();

    expect(find.text('جمعية'), findsOneWidget);
    expect(find.text('أهلاً بك في جمعية'), findsOneWidget);
    expect(find.text('متصل بالخادم'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('جمعية'))),
      TextDirection.rtl,
    );
  });

  testWidgets('renders English home in LTR', (tester) async {
    await _pumpHome(
      tester,
      locale: const Locale('en'),
      repository: _FakeBackendStatusRepository(),
    );
    await tester.pumpAndSettle();

    expect(find.text('Gamiya'), findsWidgets);
    expect(find.text('Connected to the backend'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('Gamiya').first)),
      TextDirection.ltr,
    );
  });

  testWidgets('shows the loading state while the ping is in flight', (
    tester,
  ) async {
    await _pumpHome(
      tester,
      locale: const Locale('ar'),
      repository: _FakeBackendStatusRepository(pending: true),
    );
    await tester.pump();

    expect(find.text('جارٍ التحقق من الاتصال…'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('shows the English loading state', (tester) async {
    await _pumpHome(
      tester,
      locale: const Locale('en'),
      repository: _FakeBackendStatusRepository(pending: true),
    );
    await tester.pump();

    expect(find.text('Checking connection…'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('shows the English error and a retry action', (tester) async {
    await _pumpHome(
      tester,
      locale: const Locale('en'),
      repository: _FakeBackendStatusRepository(error: const ServerError()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not reach the backend'), findsOneWidget);
    expect(
      find.text('Something went wrong on our side. Please try again.'),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('shows a localized error and a retry action', (tester) async {
    await _pumpHome(
      tester,
      locale: const Locale('ar'),
      repository: _FakeBackendStatusRepository(error: const NetworkError()),
    );
    await tester.pumpAndSettle();

    expect(find.text('تعذّر الوصول إلى الخادم'), findsOneWidget);
    expect(
      find.text('لا يوجد اتصال بالإنترنت. تحقق من الشبكة ثم أعد المحاولة.'),
      findsOneWidget,
    );
    expect(find.text('إعادة المحاولة'), findsOneWidget);
  });
}
