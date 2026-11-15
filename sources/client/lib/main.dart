import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:media_archiver/features/home/view/home_page.dart';
import 'package:media_archiver/features/login/bloc/login_bloc.dart';
import 'package:media_archiver/features/login/view/login_page.dart';
import 'package:media_archiver/features/welcome/view/welcome_page.dart';

void main() {
  runApp(const MediaArchiverApp());
}

abstract final class AppRoutes {
  static const String welcome = '/welcome';
  static const String login = '/login';
  static const String home = '/home';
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
      GoRoute(
        path: AppRoutes.home,
        name: 'home',
        pageBuilder: (context, state) =>
            _buildTransitionPage(state: state, child: const HomePage()),
      ),
    ],
  );

  static final ThemeData _theme = _buildTheme();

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
      theme: _theme,
      routerConfig: _router,
    );
  }
}
