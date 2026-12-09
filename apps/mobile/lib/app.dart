import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gamiya/core/router/app_router.dart';
import 'package:gamiya/core/theme/app_theme.dart';
import 'package:gamiya/core/theme/theme_preference_provider.dart';
import 'package:gamiya/features/auth/presentation/auth_controller.dart';
import 'package:gamiya/features/profile/presentation/profile_controller.dart';
import 'package:gamiya/l10n/generated/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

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
  late final GoRouter _router = createAppRouter(
    isAuthenticated: () =>
        ref.read(authControllerProvider).value != null ||
        ref.read(authRepositoryProvider).currentUser != null,
    refreshListenable: _routerRefresh,
  );

  @override
  void initState() {
    super.initState();
    ref.listenManual(authControllerProvider, (_, _) {
      _routerRefresh.refresh();
    });
  }

  @override
  void dispose() {
    _router.dispose();
    _routerRefresh.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
