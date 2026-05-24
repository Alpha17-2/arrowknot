import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/_placeholders/play_mode_placeholders.dart';
import '../../features/auth/presentation/screens/sign_in_screen.dart';
import '../../features/auth/presentation/viewmodels/auth_controller.dart';
import '../../features/auth/presentation/viewmodels/auth_state.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/home/presentation/screens/main_shell.dart';
import '../../features/leaderboard/presentation/screens/leaderboard_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/puzzle_engine/domain/entities/difficulty_tier.dart';
import '../../features/solo_campaign/presentation/screens/solo_game_screen.dart';
import '../../features/solo_campaign/presentation/screens/tier_levels_screen.dart';
import '../../features/solo_campaign/presentation/screens/tier_select_screen.dart';
import '../../features/splash/presentation/screens/splash_screen.dart';
import '../utils/logger.dart';
import 'route_names.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
final _shellHomeKey = GlobalKey<NavigatorState>(debugLabel: 'shellHome');
final _shellRanksKey = GlobalKey<NavigatorState>(debugLabel: 'shellRanks');
final _shellProfileKey = GlobalKey<NavigatorState>(debugLabel: 'shellProfile');

const _log = AppLogger('Router');

/// Builds the app's [GoRouter]. Provided via Riverpod so it can read
/// auth state and rebuild redirects when the user signs in or out.
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: Routes.splash,
    debugLogDiagnostics: false,
    redirect: (context, state) {
      final authState = ref.read(authControllerProvider);
      final isAuthed = authState is AuthAuthenticated;
      final loc = state.matchedLocation;

      // Splash handles its own navigation after the delay completes.
      if (loc == Routes.splash) return null;

      // Sign-in is whitelisted; if already authed, bounce to home.
      if (loc == Routes.signIn) {
        if (isAuthed) {
          _log.d('redirect → ${Routes.home} (already authed at sign-in)');
          return Routes.home;
        }
        return null;
      }

      if (!isAuthed) {
        _log.d('redirect → ${Routes.signIn} (unauthed at $loc)');
        return Routes.signIn;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: Routes.splash,
        builder: (_, _) => const SplashScreen(),
      ),
      GoRoute(
        path: Routes.signIn,
        builder: (_, _) => const SignInScreen(),
      ),

      // ─── Persistent bottom-nav shell ─────────────────────────────
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => MainShell(shell: shell),
        branches: [
          StatefulShellBranch(
            navigatorKey: _shellHomeKey,
            routes: [
              GoRoute(
                path: Routes.home,
                builder: (_, _) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _shellRanksKey,
            routes: [
              GoRoute(
                path: Routes.ranks,
                builder: (_, _) => const LeaderboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _shellProfileKey,
            routes: [
              GoRoute(
                path: Routes.profile,
                builder: (_, _) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),

      // ─── Solo campaign (full-screen, pushed above the shell) ────
      GoRoute(
        path: Routes.solo,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const TierSelectScreen(),
        routes: [
          GoRoute(
            path: 'tier/:tier',
            parentNavigatorKey: _rootNavigatorKey,
            builder: (_, s) => TierLevelsScreen(
              tier: DifficultyTier.fromId(s.pathParameters['tier']!),
            ),
          ),
          GoRoute(
            path: 'play/:levelId',
            parentNavigatorKey: _rootNavigatorKey,
            builder: (_, s) => SoloGameScreen(
              levelId: int.parse(s.pathParameters['levelId']!),
            ),
          ),
        ],
      ),

      // ─── Other play modes (still placeholder) ───────────────────
      GoRoute(
        path: Routes.ranked,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const RankedPlaceholderScreen(),
      ),
      GoRoute(
        path: Routes.room,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const FriendRoomPlaceholderScreen(),
      ),
      GoRoute(
        path: Routes.daily,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const DailyPlaceholderScreen(),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(child: Text('Route not found: ${state.uri}')),
    ),
  );

  // Re-evaluate redirects when auth state flips.
  ref.listen(authControllerProvider, (prev, next) {
    if (prev.runtimeType != next.runtimeType) router.refresh();
  });

  return router;
});
