import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/components/mood_empty_state.dart';
import 'package:mood/presentation/navigation/app_shell.dart';
import 'package:mood/presentation/screens/add_book/add_book_screen.dart';
import 'package:mood/presentation/screens/book/book_screen.dart';
import 'package:mood/presentation/screens/bookmarks/bookmark_book_screen.dart';
import 'package:mood/presentation/screens/bookmarks/bookmarks_screen.dart';
import 'package:mood/presentation/screens/favorites/favorites_screen.dart';
import 'package:mood/presentation/screens/home/home_screen.dart';
import 'package:mood/presentation/screens/reader/reader_format_dispatcher.dart';
import 'package:mood/presentation/screens/settings/licenses_screen.dart';
import 'package:mood/presentation/screens/settings/privacy_policy_screen.dart';
import 'package:mood/presentation/screens/settings/settings_screen.dart';
import 'package:mood/presentation/screens/settings/settings_screens.dart';
import 'package:mood/presentation/screens/settings/trash_screen.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/home',
    // Android exposes VIEW/SEND document URIs to Flutter as the platform
    // deep-link location. Those URIs are import payloads, not navigation
    // routes; MainActivity hands them to the import gateway separately.
    redirect: (context, state) {
      if (state.uri.scheme == 'content' || state.uri.scheme == 'file') {
        return '/home';
      }
      return null;
    },
    routes: <RouteBase>[
      GoRoute(path: '/', redirect: (context, state) => '/home'),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/home',
                name: 'home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/favorites',
                name: 'favorites',
                builder: (context, state) => const FavoritesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/bookmarks',
                name: 'bookmarks',
                builder: (context, state) => const BookmarksScreen(),
                routes: <RouteBase>[
                  GoRoute(
                    path: 'book/:bookId',
                    name: 'bookmark-book',
                    builder: (context, state) => BookmarkBookScreen(
                      bookId: state.pathParameters['bookId']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/settings',
                name: 'settings',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/books/:bookId',
        name: 'book',
        builder: (context, state) =>
            BookScreen(bookId: state.pathParameters['bookId']!),
      ),
      GoRoute(
        path: '/reader/:bookId',
        name: 'reader',
        builder: (context, state) => ReaderFormatDispatcher(
          bookId: state.pathParameters['bookId']!,
          initialCfi: state.uri.queryParameters['cfi'],
        ),
      ),
      GoRoute(
        path: '/settings/themes',
        builder: (context, state) => const SettingsThemesScreen(),
      ),
      GoRoute(
        path: '/settings/storage',
        builder: (context, state) => const SettingsStorageScreen(),
      ),
      GoRoute(
        path: '/settings/trash',
        builder: (context, state) => const TrashScreen(),
      ),
      GoRoute(
        path: '/settings/about',
        builder: (context, state) => const SettingsAboutScreen(),
      ),
      GoRoute(
        path: '/settings/policy',
        builder: (context, state) => const PrivacyPolicyScreen(),
      ),
      GoRoute(
        path: '/settings/licenses',
        builder: (context, state) => const LicensesScreen(),
      ),
      GoRoute(
        path: '/add',
        name: 'add-book',
        builder: (context, state) =>
            AddBookScreen(incomingUri: state.uri.queryParameters['uri']),
      ),
    ],
    errorBuilder: (context, state) {
      final l10n = AppLocalizations.of(context);
      return Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(MoodLayoutTokens.screenPadding),
            child: MoodEmptyState(
              title: l10n.routeErrorTitle,
              message: state.uri.toString(),
            ),
          ),
        ),
      );
    },
  );
  ref.onDispose(router.dispose);
  return router;
});
