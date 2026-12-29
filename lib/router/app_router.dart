import 'package:go_router/go_router.dart';

import '../core/routes/app_routes.dart';
import '../ui/import_lock/import_lock_screen.dart';
import '../ui/patch_review/patch_review_screen.dart';
import '../ui/shared_view/shared_read_only_screen.dart';
import '../ui/timeline/home_timeline_screen.dart';

/// Builds the application [GoRouter] mapping all MVP routes.
GoRouter createAppRouter({String initialLocation = AppRoutes.home}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const HomeTimelineScreen(),
      ),
      GoRoute(
        path: AppRoutes.patchReview,
        builder: (context, state) => const PatchReviewScreen(),
      ),
      GoRoute(
        path: AppRoutes.importLock,
        builder: (context, state) => const ImportLockScreen(),
      ),
      GoRoute(
        path: AppRoutes.sharedView,
        builder: (context, state) => SharedReadOnlyScreen(
          encodedToken: state.uri.queryParameters['data'],
        ),
      ),
    ],
  );
}
