import 'package:material_ui/material_ui.dart';

/// The "MA" logo, as shown in the home top bar and the Home navigation tab.
class AppLogo extends StatelessWidget {
  const AppLogo({this.size = 32, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/ma-refined.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      semanticLabel: 'Media Archive',
    );
  }
}
