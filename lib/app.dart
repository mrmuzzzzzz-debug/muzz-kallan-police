import 'package:flutter/material.dart';
import 'core/constants/app_info.dart';
import 'core/theme/app_theme.dart';
import 'screens/splash_screen.dart';

class MuZzApp extends StatelessWidget {
  const MuZzApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppInfo.gameTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: const SplashScreen(),
    );
  }
}
