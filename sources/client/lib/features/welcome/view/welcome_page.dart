import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_archiver/dev/page_preview.dart';
import 'package:media_archiver/main.dart';
import 'package:media_archiver/widgets/crt_background.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Initial welcome screen allowing users to sign in or continue offline.
class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  static const String _commitHash = String.fromEnvironment(
    'COMMIT_HASH',
    defaultValue: 'dev',
  );

  static final Future<PackageInfo> _packageInfoFuture =
      PackageInfo.fromPlatform();

  static String _buildMode() {
    if (kReleaseMode) return 'release';
    if (kProfileMode) return 'profile';
    return 'debug';
  }

  static String _formatVersion(PackageInfo info) {
    final build = info.buildNumber.isNotEmpty ? info.buildNumber : '0';
    return '${info.version}:$_commitHash-$build-${_buildMode()}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: CrtBackground(
        animate: true,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Spacer(),
                    Center(
                      child: Image.asset(
                        'assets/images/ma-refined.png',
                        width: 96,
                        height: 96,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.high,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Media Archive',
                      style: theme.textTheme.headlineMedium,
                      textAlign: TextAlign.center,
                    ),
                    const Spacer(),
                    FilledButton(
                      onPressed: () => context.push(AppRoutes.login),
                      child: const Text('Sign in'),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: () => context.go(AppRoutes.home),
                      child: const Text('Continue offline'),
                    ),
                    const SizedBox(height: 24),
                    FutureBuilder<PackageInfo>(
                      future: _packageInfoFuture,
                      builder: (context, snapshot) {
                        final info = snapshot.data;
                        return Text(
                          info != null ? _formatVersion(info) : '',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

@PagePreview(name: 'Welcome')
Widget welcomePagePreview() => const WelcomePage();
