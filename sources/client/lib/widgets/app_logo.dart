import 'package:material_ui/material_ui.dart';

/// The "MA" logo, as shown in the home top bar and the side rail.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/ma-refined.png',
      height: 32,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      semanticLabel: 'Media Archive',
    );
  }
}
