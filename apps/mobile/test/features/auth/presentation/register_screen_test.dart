import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gamiya/features/auth/domain/auth_repository.dart';
import 'package:gamiya/features/auth/domain/auth_user.dart';
import 'package:gamiya/features/auth/presentation/auth_controller.dart';
import 'package:gamiya/features/auth/presentation/register_screen.dart';
import 'package:gamiya/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

final class _FakeAuthRepository implements AuthRepository {
  int signUpCalls = 0;

  @override
  AuthUser? get currentUser => null;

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
  }) async {
    signUpCalls++;
  }

  @override
  Future<void> resetPassword(String email) async {}

  @override
  Stream<bool> get passwordRecoveryChanges async* {
    yield false;
  }

  @override
  Future<void> updatePassword(String password) async {}
}

void main() {
  testWidgets('registration validates required fields before calling auth', (
    tester,
  ) async {
    final repository = _FakeAuthRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(repository)],
        child: const MaterialApp(
          locale: Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: RegisterScreen(),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('register-submit')));
    await tester.pumpAndSettle();

    expect(find.text('أدخل اسمك.'), findsOneWidget);
    expect(find.text('أدخل بريدك الإلكتروني.'), findsOneWidget);
    expect(repository.signUpCalls, 0);
    expect(
      Directionality.of(tester.element(find.byKey(const Key('register-name')))),
      TextDirection.rtl,
    );
  });

  testWidgets('registration rejects mismatched passwords', (tester) async {
    final repository = _FakeAuthRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(repository)],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: RegisterScreen(),
        ),
      ),
    );

    await tester.enterText(find.byKey(const Key('register-name')), 'Alex');
    await tester.enterText(
      find.byKey(const Key('register-email')),
      'alex@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('register-password')),
      'secure-password',
    );
    await tester.enterText(
      find.byKey(const Key('register-confirm-password')),
      'different-password',
    );
    await tester.tap(find.byKey(const Key('register-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Passwords do not match.'), findsOneWidget);
    expect(repository.signUpCalls, 0);
  });

  testWidgets('shows the check-email panel when confirmation is pending', (
    tester,
  ) async {
    final repository = _FakeAuthRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(repository)],
        child: const MaterialApp(
          locale: Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: RegisterScreen(),
        ),
      ),
    );

    await tester.enterText(find.byKey(const Key('register-name')), 'Alex');
    await tester.enterText(
      find.byKey(const Key('register-email')),
      'alex@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('register-password')),
      'secure-password',
    );
    await tester.enterText(
      find.byKey(const Key('register-confirm-password')),
      'secure-password',
    );
    await tester.tap(find.byKey(const Key('register-submit')));
    await tester.pumpAndSettle();

    expect(repository.signUpCalls, 1);
    expect(find.byKey(const Key('register-check-email')), findsOneWidget);
    expect(find.text('تحقق من بريدك الإلكتروني'), findsOneWidget);
    expect(find.textContaining('alex@example.com'), findsWidgets);
  });
}
