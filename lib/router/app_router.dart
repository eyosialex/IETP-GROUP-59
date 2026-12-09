import 'package:go_router/go_router.dart';

import '../screens/home_dashboard_screen.dart';
import '../screens/login_screen.dart';
import '../screens/main_shell.dart';
import '../screens/settings_screen.dart';
import '../screens/sign_up_screen.dart';
import '../screens/welcome_screen.dart';
import '../screens/window_control_screen.dart';

GoRouter createAppRouter({String initialLocation = '/welcome'}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/welcome',
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: '/signup',
        builder: (context, state) => const SignUpScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) => MainShell(child: child),
        routes: [
          GoRoute(
            path: '/home',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: HomeDashboardScreen()),
          ),
          GoRoute(
            path: '/control',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: WindowControlScreen()),
          ),
          GoRoute(
            path: '/settings',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: SettingsScreen()),
          ),
        ],
      ),
    ],
  );
}
