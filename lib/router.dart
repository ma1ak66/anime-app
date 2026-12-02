import 'package:go_router/go_router.dart';

import 'pages/fav_page.dart';
import 'pages/home_page.dart';
import 'pages/login_page.dart';
import 'services/auth_service.dart';

final GoRouter router = GoRouter(
  initialLocation: '/home',
  // Re-run redirect whenever the user logs in or out.
  refreshListenable: AuthService.instance,
  redirect: (context, state) {
    final loggedIn = AuthService.instance.isLoggedIn;
    final atLogin = state.matchedLocation == '/login';
    if (!loggedIn) return atLogin ? null : '/login';
    if (atLogin) return '/home';
    return null;
  },
  routes: [
    GoRoute(path: '/login', builder: (context, state) => const LoginPage()),
    GoRoute(path: '/home', builder: (context, state) => const HomePage()),
    GoRoute(path: '/fav', builder: (context, state) => const FavPage()),
  ],
);
