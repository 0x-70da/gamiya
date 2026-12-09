import 'package:gamiya/features/auth/presentation/login_screen.dart';
import 'package:gamiya/features/auth/presentation/register_screen.dart';
import 'package:gamiya/features/home/presentation/home_screen.dart';
import 'package:gamiya/features/profile/presentation/profile_screen.dart';
import 'package:gamiya/l10n/generated/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Every route path lives here; widgets navigate with these names/constants.
abstract final class AppRoutes {
  /// Authenticated home screen.
  static const home = '/';
  static const homeName = 'home';
  static const login = '/login';
  static const loginName = 'login';
  static const register = '/register';
  static const registerName = 'register';
  static const profile = '/profile';
  static const profileName = 'profile';
}

/// Builds the app router. Kept in one place so deep links can be added later.
GoRouter createAppRouter({
  required bool Function() isAuthenticated,
  required Listenable refreshListenable,
}) => GoRouter(
  initialLocation: AppRoutes.home,
  refreshListenable: refreshListenable,
  redirect: (context, state) {
    final authenticated = isAuthenticated();
    final isAuthPage =
        state.matchedLocation == AppRoutes.login ||
        state.matchedLocation == AppRoutes.register;
    if (!authenticated && !isAuthPage) {
      return AppRoutes.login;
    }
    if (authenticated && isAuthPage) {
      return AppRoutes.home;
    }
    return null;
  },
  routes: [
    GoRoute(
      path: AppRoutes.home,
      name: AppRoutes.homeName,
      builder: (context, state) => const HomeScreen(),
    ),
    GoRoute(
      path: AppRoutes.login,
      name: AppRoutes.loginName,
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: AppRoutes.register,
      name: AppRoutes.registerName,
      builder: (context, state) => const RegisterScreen(),
    ),
    GoRoute(
      path: AppRoutes.profile,
      name: AppRoutes.profileName,
      builder: (context, state) => const ProfileScreen(),
    ),
  ],
  errorBuilder: (context, state) => _RouteErrorScreen(location: state.uri),
);

class _RouteErrorScreen extends StatelessWidget {
  const new({required this.location});

  final Uri location;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.errorTitle)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.wrong_location_outlined,
                size: 48,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                l10n.errorNotFound,
                style: theme.textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                location.toString(),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => context.go(AppRoutes.home),
                child: Text(l10n.retry),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
