import 'package:gamiya/features/auth/presentation/login_screen.dart';
import 'package:gamiya/features/auth/presentation/register_screen.dart';
import 'package:gamiya/features/auth/presentation/reset_password_screen.dart';
import 'package:gamiya/features/contributions/presentation/round_detail_screen.dart';
import 'package:gamiya/features/gamiyas/presentation/create_gamiya_screen.dart';
import 'package:gamiya/features/gamiyas/presentation/gamiya_detail_screen.dart';
import 'package:gamiya/features/gamiyas/presentation/gamiya_schedule_screen.dart';
import 'package:gamiya/features/gamiyas/presentation/join_gamiya_screen.dart';
import 'package:gamiya/features/home/presentation/home_screen.dart';
import 'package:gamiya/features/notifications/presentation/notification_center_screen.dart';
import 'package:gamiya/features/profile/presentation/privacy_screen.dart';
import 'package:gamiya/features/profile/presentation/profile_screen.dart';
import 'package:gamiya/features/transparency/presentation/activity_feed_screen.dart';
import 'package:gamiya/features/transparency/presentation/statement_screen.dart';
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
  static const resetPassword = '/reset-password';
  static const resetPasswordName = 'reset-password';
  static const profile = '/profile';
  static const profileName = 'profile';
  static const privacy = '/privacy';
  static const privacyName = 'privacy';
  static const createGamiya = '/gamiyas/new';
  static const createGamiyaName = 'create-gamiya';
  static const joinGamiya = '/join';
  static const joinGamiyaName = 'join-gamiya';
  static const gamiyaDetail = '/gamiyas/:gamiyaId';
  static const gamiyaDetailName = 'gamiya-detail';
  static const gamiyaSchedule = '/gamiyas/:gamiyaId/schedule';
  static const gamiyaScheduleName = 'gamiya-schedule';
  static const gamiyaRound = '/gamiyas/:gamiyaId/rounds/:roundId';
  static const gamiyaRoundName = 'gamiya-round';
  static const notifications = '/notifications';
  static const notificationsName = 'notifications';
  static const gamiyaActivity = '/gamiyas/:gamiyaId/activity';
  static const gamiyaActivityName = 'gamiya-activity';
  static const gamiyaStatement = '/gamiyas/:gamiyaId/statement';
  static const gamiyaStatementName = 'gamiya-statement';

  /// Route location for a gamiya details page.
  static String gamiyaDetailPath(String gamiyaId) => '/gamiyas/$gamiyaId';

  /// Route location for a gamiya payout schedule.
  static String gamiyaSchedulePath(String gamiyaId) =>
      '/gamiyas/$gamiyaId/schedule';

  /// Route location for a gamiya's activity feed.
  static String gamiyaActivityPath(String gamiyaId) =>
      '/gamiyas/$gamiyaId/activity';

  /// Route location for a gamiya's member statement.
  static String gamiyaStatementPath(String gamiyaId) =>
      '/gamiyas/$gamiyaId/statement';

  /// Route location for one round's contribution ledger.
  static String gamiyaRoundPath(
    String gamiyaId,
    String roundId,
    int roundNumber,
  ) => '/gamiyas/$gamiyaId/rounds/$roundId?number=$roundNumber';
}

/// Builds the app router. Kept in one place so deep links can be added later.
GoRouter createAppRouter({
  required bool Function() isAuthenticated,
  required Listenable refreshListenable,
  GlobalKey<NavigatorState>? navigatorKey,
}) => GoRouter(
  navigatorKey: navigatorKey,
  initialLocation: AppRoutes.home,
  refreshListenable: refreshListenable,
  redirect: (context, state) {
    final authenticated = isAuthenticated();
    final isAuthPage =
        state.matchedLocation == AppRoutes.login ||
        state.matchedLocation == AppRoutes.register;
    // The reset page is reachable signed-out (expired-link notice) and
    // signed-in (recovery session): it handles both itself.
    final isResetPage = state.matchedLocation == AppRoutes.resetPassword;
    if (!authenticated && !isAuthPage && !isResetPage) {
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
      builder: (context, state) => LoginScreen(
        showLinkExpired: state.uri.queryParameters['auth_error'] == '1',
      ),
    ),
    GoRoute(
      path: AppRoutes.register,
      name: AppRoutes.registerName,
      builder: (context, state) => const RegisterScreen(),
    ),
    GoRoute(
      path: AppRoutes.resetPassword,
      name: AppRoutes.resetPasswordName,
      builder: (context, state) => const ResetPasswordScreen(),
    ),
    GoRoute(
      path: AppRoutes.profile,
      name: AppRoutes.profileName,
      builder: (context, state) => const ProfileScreen(),
    ),
    GoRoute(
      path: AppRoutes.privacy,
      name: AppRoutes.privacyName,
      builder: (context, state) => const PrivacyScreen(),
    ),
    GoRoute(
      path: AppRoutes.createGamiya,
      name: AppRoutes.createGamiyaName,
      builder: (context, state) => const CreateGamiyaScreen(),
    ),
    GoRoute(
      path: AppRoutes.joinGamiya,
      name: AppRoutes.joinGamiyaName,
      builder: (context, state) =>
          JoinGamiyaScreen(initialCode: state.uri.queryParameters['code']),
    ),
    GoRoute(
      path: AppRoutes.gamiyaSchedule,
      name: AppRoutes.gamiyaScheduleName,
      builder: (context, state) =>
          GamiyaScheduleScreen(gamiyaId: state.pathParameters['gamiyaId']!),
    ),
    GoRoute(
      path: AppRoutes.gamiyaActivity,
      name: AppRoutes.gamiyaActivityName,
      builder: (context, state) =>
          ActivityFeedScreen(gamiyaId: state.pathParameters['gamiyaId']!),
    ),
    GoRoute(
      path: AppRoutes.gamiyaStatement,
      name: AppRoutes.gamiyaStatementName,
      builder: (context, state) =>
          StatementScreen(gamiyaId: state.pathParameters['gamiyaId']!),
    ),
    GoRoute(
      path: AppRoutes.notifications,
      name: AppRoutes.notificationsName,
      builder: (context, state) => const NotificationCenterScreen(),
    ),
    GoRoute(
      path: AppRoutes.gamiyaRound,
      name: AppRoutes.gamiyaRoundName,
      builder: (context, state) => RoundDetailScreen(
        gamiyaId: state.pathParameters['gamiyaId']!,
        roundId: state.pathParameters['roundId']!,
        roundNumber:
            int.tryParse(state.uri.queryParameters['number'] ?? '') ?? 0,
      ),
    ),
    GoRoute(
      path: AppRoutes.gamiyaDetail,
      name: AppRoutes.gamiyaDetailName,
      builder: (context, state) =>
          GamiyaDetailScreen(gamiyaId: state.pathParameters['gamiyaId']!),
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
