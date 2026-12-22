import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:sancta_via_shared_ui/sancta_via_shared_ui.dart';

import '../screens/home/home_screen.dart';
import '../screens/settings/prayer_settings_screen.dart';
import '../screens/prayer/prayer_list_screen.dart';
import '../screens/prayer/prayer_detail_screen.dart';
import '../screens/search/search_screen.dart';
import '../screens/categories/categories_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  debugLogDiagnostics: false,

  routes: [
    // Home route
    GoRoute(
      path: '/',
      name: 'home',
      builder: (context, state) => const HomeScreen(),
    ),

    // Prayer features
    GoRoute(
      path: '/prayers',
      name: 'prayers',
      builder: (context, state) => const PrayerListScreen(title: 'Prayers'),
    ),
    GoRoute(
      path: '/prayer/:prayerId',
      name: 'prayer-detail',
      builder: (context, state) {
        final prayerId = state.pathParameters['prayerId']!;
        return PrayerDetailScreen(prayerId: prayerId);
      },
    ),
    GoRoute(
      path: '/categories',
      name: 'categories',
      builder: (context, state) => const CategoriesScreen(),
    ),
    GoRoute(
      path: '/search',
      name: 'search',
      builder: (context, state) => const SearchScreen(),
    ),

    // Settings
    GoRoute(
      path: '/settings',
      name: 'settings',
      builder: (context, state) => const PrayerSettingsScreen(),
    ),
  ],

  // Error handling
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
            onPressed: () => context.go('/'),
            child: const Text('Go Home'),
          ),
        ],
      ),
    ),
  ),
);
