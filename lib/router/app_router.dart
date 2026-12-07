import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';

import '../screens/home_screen.dart';
import '../screens/live_screen.dart';
import '../screens/login_screen.dart';
import 'go_router_refresh_stream.dart';

final router = GoRouter(
  initialLocation: '/',

  refreshListenable: GoRouterRefreshStream(
    FirebaseAuth.instance.authStateChanges(),
  ),
  redirect: (context, state) {
    final signedIn = FirebaseAuth.instance.currentUser != null;
    final atLogin = state.matchedLocation == '/login';

    if (!signedIn && !atLogin) return '/login'; 
    if (signedIn && atLogin) return '/'; 
    return null; // allow
  },
    routes: [
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
    GoRoute(path: '/live', builder: (context, state) => const LiveScreen()),
  ],
);