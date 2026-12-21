import 'package:flutter/material.dart';
import '../core/constants/app_info.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/fade_route.dart';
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
    return Scaffold(
      body: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOut,
          builder: (context, v, child) => Opacity(
            opacity: v,
            child: Transform.translate(offset: Offset(0, 20 * (1 - v)), child: child),
          ),
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.masks, size: 48, color: AppColors.gold),
                  SizedBox(width: 20),
                  Icon(Icons.shield_outlined, size: 48, color: AppColors.blue),
                ],
              ),
              SizedBox(height: 24),
              Text(
                AppInfo.gameTitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w700,
                  color: AppColors.gold,
                  height: 1.3,
                ),
              ),
              SizedBox(height: 12),
              Text('by ${AppInfo.companyName}',
                  style: TextStyle(fontSize: 14, color: AppColors.muted)),
            ],
          ),
        ),
      ),
    );
  }
}
