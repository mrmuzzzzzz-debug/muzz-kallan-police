import 'package:flutter/material.dart';
import '../core/constants/app_images.dart';
import '../core/constants/app_info.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/fade_route.dart';
import '../widgets/sprite_image.dart';
import 'main_menu_screen.dart';

class TitleScreen extends StatefulWidget {
  const TitleScreen({super.key});

  @override
  State<TitleScreen> createState() => _TitleScreenState();
}

class _TitleScreenState extends State<TitleScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2800), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(fadeRoute(const MainMenuScreen()));
    });
  }

  @override
  Widget build(BuildContext context) {
    final width =
        (MediaQuery.of(context).size.width - 48).clamp(200.0, 420.0).toDouble();
    return Scaffold(
      body: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOut,
          builder: (context, v, child) => Opacity(
            opacity: v,
            child: Transform.translate(
                offset: Offset(0, 20 * (1 - v)), child: child),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                label: AppInfo.gameTitle,
                child: SpriteImage(sprite: AppImages.titleLogo, width: width),
              ),
              const SizedBox(height: 12),
              const Text('by ${AppInfo.companyName}',
                  style: TextStyle(fontSize: 14, color: AppColors.muted)),
            ],
          ),
        ),
      ),
    );
  }
}
