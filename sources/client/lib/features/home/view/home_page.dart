import 'package:flutter/material.dart';
import 'package:media_archiver/widgets/crt_background.dart';

/// Main home screen of the application.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Image.asset(
          'assets/images/ma-refined.png',
          height: 32,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
          semanticLabel: 'Media Archive',
        ),
      ),
      body: CrtBackground(
        child: SafeArea(
          child: Center(
            child: Text('Home', style: theme.textTheme.headlineMedium),
          ),
        ),
      ),
    );
  }
}
