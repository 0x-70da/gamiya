import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gamiya/core/errors/app_error.dart';
import 'package:gamiya/features/auth/domain/auth_repository.dart';
import 'package:gamiya/features/auth/domain/auth_user.dart';
import 'package:gamiya/features/auth/presentation/auth_controller.dart';
import 'package:gamiya/features/auth/presentation/login_screen.dart';
import 'package:gamiya/features/auth/presentation/register_screen.dart';
import 'package:gamiya/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class _FakeAuthRepository implements AuthRepository {
  late Future<void> Function() action;
  @override
  AuthUser? get currentUser => null;

  @override
  Stream<AuthUser?> get authChanges => const Stream.empty();

  @override
  Future<void> signIn({required String email, required String password}) =>
      action();

  @override
  Future<void> signOut() async {}

  @override
  Future<void> handleDeepLink(Uri uri) async {}

  @override
  Future<void> signUp({
    required String email,
    required String password,
    required String displayName,
  }) => action();
}

const List<({Locale locale, String networkError})> _locales = [
  (
    locale: Locale('ar'),
    networkError:
        'لا يوجد اتصال بالإنترنت. تحقق من الشبكة ثم '
        'أعد المحاولة.',
  ),
  (
    locale: Locale('en'),
    networkError: 'No internet connection. Check your network and try again.',
  ),
];

void main() {
  for (final config in _locales) {
    testWidgets('login loading/error (${config.locale.languageCode})', (
      tester,
    ) async {
      final action = Completer<void>();
      await _pumpScreen(
        tester,
        locale: config.locale,
        screen: const LoginScreen(),
        repository: _FakeAuthRepository()..action = () => action.future,
      );

      await tester.enterText(
        find.byKey(const Key('login-email')),
        'user@example.com',
      );
      await tester.enterText(
        find.byKey(const Key('login-password')),
        'valid-password',
      );
      await tester.tap(find.byKey(const Key('login-submit')));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byKey(const Key('login-email')))),
        config.locale.languageCode == 'ar'
            ? TextDirection.rtl
            : TextDirection.ltr,
      );

      action.completeError(const NetworkError());
      await tester.pumpAndSettle();

      expect(find.text(config.networkError), findsOneWidget);
    });

    testWidgets(
      'login shows the expired-link notice (${config.locale.languageCode})',
      (tester) async {
        await _pumpScreen(
          tester,
          locale: config.locale,
          screen: const LoginScreen(showLinkExpired: true),
          repository: _FakeAuthRepository()..action = () async {},
        );

        expect(find.byKey(const Key('auth-link-expired')), findsOneWidget);
      },
    );

    testWidgets('registration loading/error (${config.locale.languageCode})', (
      tester,
    ) async {
      final action = Completer<void>();
      await _pumpScreen(
        tester,
        locale: config.locale,
        screen: const RegisterScreen(),
        repository: _FakeAuthRepository()..action = () => action.future,
      );

      await tester.enterText(
        find.byKey(const Key('register-name')),
        'Test User',
      );
      await tester.enterText(
        find.byKey(const Key('register-email')),
        'user@example.com',
      );
      await tester.enterText(
        find.byKey(const Key('register-password')),
        'valid-password',
      );
      await tester.enterText(
        find.byKey(const Key('register-confirm-password')),
        'valid-password',
      );
      await tester.ensureVisible(find.byKey(const Key('register-submit')));
      await tester.tap(find.byKey(const Key('register-submit')));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      action.completeError(const NetworkError());
      await tester.pumpAndSettle();

      expect(find.text(config.networkError), findsOneWidget);
    });
  }
}

Future<void> _pumpScreen(
  WidgetTester tester, {
  required Locale locale,
  required Widget screen,
  required AuthRepository repository,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [authRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: screen,
      ),
    ),
  );
  await tester.pump();
}
