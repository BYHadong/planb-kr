// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/routes/app_routes.dart';
import '../ui/import_lock/import_lock_screen.dart';
import '../ui/memories/memories_archive_screen.dart';
import '../ui/patch_review/patch_review_screen.dart';
import '../ui/plan_b/plan_b_studio_screen.dart';
import '../ui/settings/trip_share_settings_screen.dart';
import '../ui/shared_view/shared_read_only_screen.dart';
import '../ui/shell/planb_shell_scaffold.dart';
import '../ui/timeline/home_timeline_screen.dart';
import '../ui/trips/trips_hub_screen.dart';

/// Riverpod-managed [GoRouter] instance disposed automatically with scope.
final appRouterProvider = Provider<GoRouter>((ref) {
  final router = createAppRouter();
  ref.onDispose(router.dispose);
  return router;
});

/// Builds the application [GoRouter] with a 5-tab [StatefulShellRoute]
/// and full-screen root routes for `/patch-review` and `/share`.
GoRouter createAppRouter({String initialLocation = AppRoutes.home}) {
  final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: initialLocation,
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('페이지를 찾을 수 없습니다')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(Icons.explore_off_rounded, size: 48),
              const SizedBox(height: 12),
              Text(
                '요청하신 경로(${state.uri.path})를 열 수 없습니다.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => context.go(AppRoutes.home),
                child: const Text('일정으로 돌아가기'),
              ),
            ],
          ),
        ),
      ),
    ),
    routes: <RouteBase>[
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => PlanBShellScaffold(
          navigationShell: navigationShell,
        ),
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomeTimelineScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.planB,
                builder: (context, state) => const PlanBStudioScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.importLock,
                builder: (context, state) => const ImportLockScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.memories,
                builder: (context, state) => const MemoriesArchiveScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.tripHub,
                builder: (context, state) => const TripShareSettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.patchReview,
        builder: (context, state) => const PatchReviewScreen(),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.sharedView,
        builder: (context, state) => SharedReadOnlyScreen(
          encodedToken: state.uri.queryParameters['data'],
        ),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.trips,
        builder: (context, state) => const TripsHubScreen(),
      ),
    ],
  );
}
