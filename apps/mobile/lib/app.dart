import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gamiya/core/config/auth_redirect.dart';
import 'package:gamiya/core/router/app_router.dart';
import 'package:gamiya/core/theme/app_theme.dart';
import 'package:gamiya/core/theme/theme_preference_provider.dart';
import 'package:gamiya/features/auth/presentation/auth_controller.dart';
import 'package:gamiya/features/notifications/domain/notification_intent.dart';
import 'package:gamiya/features/notifications/presentation/notification_providers.dart';
import 'package:gamiya/features/profile/presentation/profile_controller.dart';
import 'package:gamiya/features/updates/domain/app_update_info.dart';
import 'package:gamiya/features/updates/presentation/app_update_dialog.dart';
import 'package:gamiya/features/updates/presentation/update_providers.dart';
import 'package:gamiya/l10n/generated/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Root widget of the Gamiya app.
///
/// Arabic is the product default when no profile locale is available. The
/// optional [locale] override lets widget tests render the English (LTR)
/// variant as well.
class GamiyaApp extends ConsumerStatefulWidget {
  const new({super.key, this.locale});

  /// Overrides the default Arabic locale (used by tests).
  final Locale? locale;

  @override
  ConsumerState<GamiyaApp> createState() => _GamiyaAppState();
}

class _GamiyaAppState extends ConsumerState<GamiyaApp> {
  final _routerRefresh = _RouterRefresh();
  final _navigatorKey = GlobalKey<NavigatorState>();
  late final GoRouter _router = createAppRouter(
    isAuthenticated: () =>
        ref.read(authControllerProvider).value != null ||
        ref.read(authRepositoryProvider).currentUser != null,
    refreshListenable: _routerRefresh,
    navigatorKey: _navigatorKey,
  );

  String get _currentLocale =>
      widget.locale?.languageCode ??
      ref.read(profileControllerProvider).value?.locale ??
      'ar';

  void _navigate(NotificationIntent intent) {
    final context = _navigatorKey.currentContext;
    if (context == null) return;
    final router = GoRouter.of(context);
    switch (intent) {
      case RoundIntent(:final gamiyaId, :final roundId, :final roundNumber):
        unawaited(
          router.push(
            AppRoutes.gamiyaRoundPath(gamiyaId, roundId, roundNumber),
          ),
        );
      case GamiyaIntent(:final gamiyaId):
        unawaited(router.push(AppRoutes.gamiyaDetailPath(gamiyaId)));
    }
  }

  final _appLinks = AppLinks();
  StreamSubscription<Uri>? _linkSubscription;

  final _handledLinks = <String>{};
  int? _shownUpdateBuild;

  Future<void> _handleAuthLink(Uri uri) async {
    // Initial-link and stream can both deliver the same URI: handle once.
    if (!_handledLinks.add(uri.toString())) return;
    final inviteCode = parseInviteCode(uri);
    if (inviteCode != null) {
      if (ref.read(authRepositoryProvider).currentUser == null) {
        // Signed out: stash the code and open join after sign-in completes.
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('pending-invite-code', inviteCode);
        } on Object {
          // Best effort: the code remains shareable via the join screen.
        }
        return;
      }
      unawaited(_router.push('${AppRoutes.joinGamiya}?code=$inviteCode'));
      return;
    }
    if (!isAuthRedirectUri(uri)) return;
    final established = await ref
        .read(authControllerProvider.notifier)
        .handleDeepLink(uri);
    if (!mounted) return;
    final signedIn =
        established || ref.read(authRepositoryProvider).currentUser != null;
    if (!signedIn) {
      _router.go('${AppRoutes.login}?auth_error=1');
    }
  }

  @override
  void initState() {
    super.initState();
    unawaited(
      _appLinks
          .getInitialLink()
          .then((uri) {
            if (uri != null) unawaited(_handleAuthLink(uri));
          })
          .catchError((Object _) {}),
    );
    _linkSubscription = _appLinks.uriLinkStream.listen(
      (uri) => unawaited(_handleAuthLink(uri)),
      onError: (Object _, StackTrace _) {},
    );
    ref.read(messagingCoordinatorProvider).onNavigate = _navigate;
    ref.read(messagingCoordinatorProvider).flushPendingIntent();
    ref.listenManual(authControllerProvider, (previous, next) {
      _routerRefresh.refresh();
      final coordinator = ref.read(messagingCoordinatorProvider);
      if (next.value != null) {
        unawaited(coordinator.ensureRegistered(locale: _currentLocale));
        coordinator.flushPendingIntent();
        unawaited(_handlePostSignIn());
      } else if (previous?.value != null) {
        unawaited(coordinator.handleSignOut());
      }
    });
    ref.listenManual(profileControllerProvider, (previous, next) {
      final previousLocale = previous?.value?.locale;
      final nextLocale = next.value?.locale;
      if (nextLocale != null && nextLocale != previousLocale) {
        unawaited(
          ref
              .read(messagingCoordinatorProvider)
              .ensureRegistered(locale: nextLocale),
        );
      }
    });
    ref.listenManual(passwordRecoveryProvider, (_, next) {
      if (next.value == true) {
        _router.go(AppRoutes.resetPassword);
      }
    });
  }

  /// Post-sign-in side effects that must not run for a password-recovery
  /// sign-in: consuming a stashed invite code or popping the update dialog
  /// would fight the set-new-password screen the recovery listener opens.
  Future<void> _handlePostSignIn() async {
    // Let the recovery event land first (same broadcast, later subscriber).
    await Future<void>.microtask(() {});
    if (!mounted || ref.read(passwordRecoveryProvider).value == true) {
      return;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final pendingCode = prefs.getString('pending-invite-code');
      if (pendingCode != null) {
        await prefs.remove('pending-invite-code');
        unawaited(_router.push('${AppRoutes.joinGamiya}?code=$pendingCode'));
      }
    } on Object {
      // Best effort: the invite code remains shareable via the join screen.
    }
    await _maybeShowUpdate();
  }

  /// Shows the update dialog at most once per build, only while signed in
  /// (the manifest check may finish before a session exists).
  Future<void> _maybeShowUpdate([AppUpdateInfo? known]) async {
    if (!mounted) return;
    if (ref.read(authRepositoryProvider).currentUser == null) return;
    var info = known;
    if (info == null) {
      try {
        info = await ref.read(appUpdateProvider.future);
      } on Object {
        return;
      }
    }
    if (info == null || !mounted || _shownUpdateBuild == info.latestBuild) {
      return;
    }
    final updateInfo = info;
    if (ref.read(authRepositoryProvider).currentUser == null) return;
    final dialogContext = _navigatorKey.currentContext;
    if (dialogContext == null || !dialogContext.mounted) return;
    _shownUpdateBuild = updateInfo.latestBuild;
    await showAppUpdateDialog(
      dialogContext,
      updateInfo,
      onDeclined: () async {
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setInt('update-declined-build', updateInfo.latestBuild);
        } on Object {
          // Snooze persistence is best effort.
        }
      },
    );
  }

  @override
  void dispose() {
    unawaited(_linkSubscription?.cancel() ?? Future.value());
    _router.dispose();
    _routerRefresh.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(appUpdateProvider, (_, next) {
      final info = next.asData?.value;
      if (info != null) {
        unawaited(_maybeShowUpdate(info));
      }
    });
    final themeMode = ref.watch(themePreferenceProvider).value;
    final profileLocale = ref.watch(
      profileControllerProvider.select((profile) => profile.value?.locale),
    );
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode ?? ThemeMode.system,
      locale: widget.locale ?? Locale(profileLocale ?? 'ar'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        // Material/Cupertino/Widgets delegates matching `package:material_ui`.
        ...GlobalMaterialLocalizations.delegates,
      ],
      routerConfig: _router,
      debugShowCheckedModeBanner: false,
    );
  }
}

class _RouterRefresh extends ChangeNotifier {
  void refresh() => notifyListeners();
}
