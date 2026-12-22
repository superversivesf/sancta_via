import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sancta_via_shared_ui/sancta_via_shared_ui.dart'
    hide AppLogger, PrivacyPolicyScreen;
import '../services/auth_service.dart';
import '../utils/logger.dart';

import '../features/auth/views/pin_auth_screen.dart';
import '../features/home/views/home_screen.dart';
import '../features/novenas/views/novena_list_screen.dart';
import '../features/novenas/views/novena_detail_screen.dart';
import '../features/novenas/views/novena_configuration_screen.dart';
import '../features/novenas/views/active_novena_dashboard.dart';
import '../features/novenas/views/daily_novena_screen.dart';
import '../features/settings/views/novena_settings_screen.dart';
import '../features/settings/views/theme_preview_screen.dart';
import '../features/settings/views/pin_setup_screen.dart';
import '../features/settings/views/privacy_policy_screen.dart';
import '../features/auth/views/auth_screen.dart';
import 'route_names.dart';

enum PinStatus { hasPin, noPin, error }

GoRouter createAppRouter(AuthService authService) {
  return GoRouter(
    initialLocation: '/',
    debugLogDiagnostics: false,
    routes: [
      GoRoute(
        path: '/',
        name: RouteNames.home,
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/auth',
        name: RouteNames.auth,
        builder: (context, state) => const AuthScreen(),
      ),
      GoRoute(
        path: '/auth/pin',
        name: RouteNames.pinAuth,
        builder: (context, state) => const PinAuthScreen(),
      ),
      GoRoute(
        path: '/error',
        name: 'error',
        builder: (context, state) => SafeAreaScaffold(
          appBar: AppBar(title: const Text('Error')),
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 64),
                const SizedBox(height: 16),
                Text(
                  'Secure storage unavailable',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                const Text('Please restart the app and try again.'),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => context.go('/'),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/settings',
        name: RouteNames.settings,
        builder: (context, state) => const NovenaSettingsScreen(),
        routes: [
          GoRoute(
            path: 'theme-preview',
            name: RouteNames.themePreview,
            builder: (context, state) => const ThemePreviewScreen(),
          ),
          GoRoute(
            path: 'pin-setup',
            name: RouteNames.pinSetup,
            builder: (context, state) => const PinSetupScreen(),
          ),
          GoRoute(
            path: 'privacy-policy',
            name: RouteNames.privacyPolicy,
            builder: (context, state) => const PrivacyPolicyScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/novenas',
        name: RouteNames.novenas,
        builder: (context, state) => const NovenaListScreen(),
        routes: [
          GoRoute(
            path: 'active',
            name: RouteNames.activeNovena,
            builder: (context, state) {
              AppLogger.debug(
                '🔍 [ROUTES] Building ActiveNovenaDashboard',
                'NOVENA_ROUTES',
              );
              return const ActiveNovenaDashboard();
            },
            routes: [
              GoRoute(
                path: 'day/:dayNumber',
                name: RouteNames.dailyNovena,
                builder: (context, state) {
                  final dayNumber = int.parse(
                    state.pathParameters['dayNumber']!,
                  );
                  AppLogger.debug(
                    '🔍 [ROUTES] Building DailyNovenaScreen for day $dayNumber',
                    'NOVENA_ROUTES',
                  );
                  return DailyNovenaScreen(dayNumber: dayNumber);
                },
              ),
            ],
          ),
          GoRoute(
            path: ':novenaId',
            name: RouteNames.novenaDetail,
            builder: (context, state) {
              final novenaId = state.pathParameters['novenaId']!;
              AppLogger.debug(
                '🔍 [ROUTES] Building NovenaDetailScreen with novenaId: "$novenaId"',
                'NOVENA_ROUTES',
              );
              return NovenaDetailScreen(novenaId: novenaId);
            },
            routes: [
              GoRoute(
                path: 'configure',
                name: RouteNames.novenaConfiguration,
                builder: (context, state) {
                  final novenaId = state.pathParameters['novenaId']!;
                  AppLogger.debug(
                    '🔍 [ROUTES] Building NovenaConfigurationScreen with novenaId: "$novenaId"',
                    'NOVENA_ROUTES',
                  );
                  return NovenaConfigurationScreen(novenaId: novenaId);
                },
              ),
            ],
          ),
        ],
      ),
    ],
    redirect: (BuildContext context, GoRouterState state) async {
      try {
        final location = state.matchedLocation;
        final uri = state.uri.path;

        // Allow auth and error routes always
        if (location == '/auth' ||
            location == '/auth/pin' ||
            location == '/error' ||
            uri == '/error') {
          return null;
        }

        PinStatus pinStatus;
        try {
          final hasPin = await authService.hasPinCode();
          pinStatus = hasPin ? PinStatus.hasPin : PinStatus.noPin;
        } catch (e, stackTrace) {
          AppLogger.error(
            'Failed to check PIN status in redirect',
            e,
            stackTrace,
            'ROUTER',
          );
          pinStatus = PinStatus.error;
        }

        if (pinStatus == PinStatus.error) {
          return '/error';
        }

        if (pinStatus == PinStatus.hasPin && !authService.isAuthenticated) {
          AppLogger.debug(
            'PIN configured and not authenticated, redirecting to /auth',
            'ROUTER',
          );
          // Preserve deep-link as returnTo
          final target = state.uri.toString();
          if (target != '/' && target != '/auth' && target != '/auth/pin') {
            return '/auth?returnTo=${Uri.encodeComponent(target)}';
          }
          return '/auth';
        }

        AppLogger.debug('Route: ${state.matchedLocation}', 'ROUTER');
        return null;
      } catch (e, stackTrace) {
        AppLogger.error('Router redirect error', e, stackTrace, 'ROUTER');
        return '/error';
      }
    },
    errorBuilder: (context, state) => SafeAreaScaffold(
      appBar: AppBar(
        title: const Text('Page Not Found'),
        automaticallyImplyLeading: true,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64),
            const SizedBox(height: 16),
            Text(
              'Page Not Found',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text('No route found for ${state.uri.path}'),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => context.goNamed(RouteNames.home),
              child: const Text('Go Home'),
            ),
          ],
        ),
      ),
    ),
  );
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final authService = ref.watch(authServiceProvider);
  return createAppRouter(authService);
});
