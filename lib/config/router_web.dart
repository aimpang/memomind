import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../screens_web/login_screen_web.dart';
import '../screens_web/memo_list_screen_web.dart';
import '../screens_web/memo_editor_screen_web.dart';
import '../screens_web/brainstorm_screen_web.dart';
import '../screens_web/settings_screen_web.dart';
import '../screens_web/profile_screen_web.dart';
import '../providers_web/auth_provider_web.dart';

final routerWebProvider = Provider<GoRouter>((ref) {
  final isLoggedIn = ref.watch(isLoggedInProvider);

  return GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      final isAuthRoute = state.matchedLocation == '/login';
      if (!isLoggedIn && !isAuthRoute) return '/login';
      if (isLoggedIn && isAuthRoute) return '/';
      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const MemoListScreenWeb(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreenWeb(),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileScreenWeb(),
      ),
      GoRoute(
        path: '/memo/new',
        builder: (context, state) => const MemoEditorScreenWeb(),
      ),
      GoRoute(
        path: '/memo/:id',
        builder: (context, state) => MemoEditorScreenWeb(
          memoId: state.pathParameters['id'],
        ),
      ),
      GoRoute(
        path: '/brainstorm/:memoId',
        builder: (context, state) => BrainstormScreenWeb(
          memoId: state.pathParameters['memoId']!,
        ),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreenWeb(),
      ),
    ],
  );
});
