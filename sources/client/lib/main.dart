import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:media_archiver/data/database/app_database.dart';
import 'package:media_archiver/data/repositories/media_repository.dart';
import 'package:media_archiver/dev/page_preview.dart';
import 'package:media_archiver/dev/sample_media_items.dart';
import 'package:media_archiver/features/add_item/view/add_item_page.dart';
import 'package:media_archiver/features/home/view/home_page.dart';
import 'package:media_archiver/features/library/view/library_page.dart';
import 'package:media_archiver/features/login/bloc/login_bloc.dart';
import 'package:media_archiver/features/login/view/login_page.dart';
import 'package:media_archiver/features/search/view/search_page.dart';
import 'package:media_archiver/features/shell/view/app_shell.dart';
import 'package:media_archiver/features/welcome/view/welcome_page.dart';
import 'package:media_archiver/widgets/stored_media_items.dart';

void main() {
  runApp(
    // One database for the whole app, opened on first use and closed when
    // the app shuts down.
    RepositoryProvider(
      create: (_) => MediaRepository(AppDatabase()),
      dispose: (repository) => repository.close(),
      child: const MediaArchiverApp(),
    ),
  );
}

abstract final class AppRoutes {
  static const String welcome = '/welcome';
  static const String login = '/login';
  static const String home = '/home';
  static const String search = '/search';
  static const String library = '/library';
  static const String addItem = '/add';
}

class MediaArchiverApp extends StatelessWidget {
  const MediaArchiverApp({super.key});

  static CustomTransitionPage<void> _buildTransitionPage({
    required GoRouterState state,
    required Widget child,
  }) {
    return CustomTransitionPage<void>(
      key: state.pageKey,
      transitionDuration: const Duration(milliseconds: 260),
      reverseTransitionDuration: const Duration(milliseconds: 220),
      child: child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        if (MediaQuery.disableAnimationsOf(context)) {
          return child;
        }
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.04),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  static final GoRouter _router = GoRouter(
    initialLocation: AppRoutes.welcome,
    routes: [
      GoRoute(
        path: AppRoutes.welcome,
        name: 'welcome',
        pageBuilder: (context, state) =>
            _buildTransitionPage(state: state, child: const WelcomePage()),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        pageBuilder: (context, state) => _buildTransitionPage(
          state: state,
          child: BlocProvider(
            create: (_) => LoginBloc(),
            child: const LoginPage(),
          ),
        ),
      ),
      // Full screen, over the tabs.
      GoRoute(
        path: AppRoutes.addItem,
        name: 'addItem',
        pageBuilder: (context, state) =>
            _buildTransitionPage(state: state, child: const AddItemPage()),
      ),
      // Tabs behind the bottom navigation bar. Each branch keeps its own
      // state (scroll position etc.) while another tab is shown.
      StatefulShellRoute.indexedStack(
        pageBuilder: (context, state, navigationShell) => _buildTransitionPage(
          state: state,
          child: AppShell(
            currentIndex: navigationShell.currentIndex,
            // Tapping the current tab again goes back to that tab's start.
            onTabSelected: (index) => navigationShell.goBranch(
              index,
              initialLocation: index == navigationShell.currentIndex,
            ),
            child: navigationShell,
          ),
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                name: 'home',
                builder: (context, state) => StoredMediaItems(
                  builder: (context, items) => HomePage(items: items),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.search,
                name: 'search',
                builder: (context, state) => const SearchPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.library,
                name: 'library',
                builder: (context, state) => StoredMediaItems(
                  builder: (context, items) => LibraryPage(items: items),
                ),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  /// App-wide theme, also used by widget previews.
  static final ThemeData theme = _buildTheme();

  static ThemeData _buildTheme() {
    final base = ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.deepPurple,
        brightness: Brightness.dark,
      ),
    );

    return base.copyWith(textTheme: _spaceMonoTextTheme(base.textTheme));
  }

  static TextTheme _spaceMonoTextTheme(TextTheme base) {
    const apply = GoogleFonts.spaceMono;
    return TextTheme(
      displayLarge: apply(textStyle: base.displayLarge),
      displayMedium: apply(textStyle: base.displayMedium),
      displaySmall: apply(textStyle: base.displaySmall),
      headlineLarge: apply(textStyle: base.headlineLarge),
      headlineMedium: apply(textStyle: base.headlineMedium),
      headlineSmall: apply(textStyle: base.headlineSmall),
      titleLarge: apply(textStyle: base.titleLarge),
      titleMedium: apply(textStyle: base.titleMedium),
      titleSmall: apply(textStyle: base.titleSmall),
      bodyLarge: apply(textStyle: base.bodyLarge),
      bodyMedium: apply(textStyle: base.bodyMedium),
      bodySmall: apply(textStyle: base.bodySmall),
      labelLarge: apply(textStyle: base.labelLarge),
      labelMedium: apply(textStyle: base.labelMedium),
      labelSmall: apply(textStyle: base.labelSmall),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Media Archive',
      theme: theme,
      routerConfig: _router,
    );
  }
}

// Every page as it looks in the app, side by side in the Widget Preview
// panel. Tab pages are shown inside the shell, with the navigation bar.
// Static: taps don't navigate here.

@PagePreview(name: 'Welcome', groupBySize: true)
Widget appWelcomePreview() => welcomePagePreview();

@PagePreview(name: 'Login', groupBySize: true)
Widget appLoginPreview() => loginPagePreview();

@PagePreview(name: 'Home', groupBySize: true)
Widget appHomePreview() => _shellPreview(0, HomePage(items: sampleMediaItems));

@PagePreview(name: 'Search', groupBySize: true)
Widget appSearchPreview() => _shellPreview(1, const SearchPage());

@PagePreview(name: 'Library', groupBySize: true)
Widget appLibraryPreview() =>
    _shellPreview(2, LibraryPage(items: sampleMediaItems));

@PagePreview(name: 'Add title', groupBySize: true)
Widget appAddItemPreview() => addItemPagePreview();

Widget _shellPreview(int tab, Widget page) =>
    AppShell(currentIndex: tab, onTabSelected: (_) {}, child: page);
