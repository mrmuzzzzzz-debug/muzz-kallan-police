import 'package:flutter/material.dart';
import '../core/constants/app_info.dart';
import '../core/theme/app_theme.dart';
import '../widgets/muzz_buttons.dart';
import 'play_mode_screen.dart';

class MainMenuScreen extends StatelessWidget {
  const MainMenuScreen({super.key});

  void _soon(BuildContext context, String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SquareIconButton(
                    icon: Icons.person_outline,
                    tooltip: 'Profile',
                    onPressed: () => _soon(context, 'Profile comes in Stage 3'),
                  ),
                  SquareIconButton(
                    icon: Icons.settings_outlined,
                    tooltip: 'Settings',
                    onPressed: () => _soon(context, 'Settings come in Stage 7'),
                  ),
                ],
              ),
              const Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.masks, size: 44, color: AppColors.gold),
                          SizedBox(width: 18),
                          Icon(Icons.shield_outlined,
                              size: 44, color: AppColors.blue),
                        ],
                      ),
                      SizedBox(height: 20),
                      Text(
                        AppInfo.gameTitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          color: AppColors.gold,
                          height: 1.3,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text('by ${AppInfo.companyName}',
                          style:
                              TextStyle(fontSize: 14, color: AppColors.muted)),
                    ],
                  ),
                ),
              ),
              GoldButton(
                label: 'PLAY',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PlayModeScreen()),
                ),
              ),
              const SizedBox(height: 14),
              SoftButton(
                label: 'RULES',
                onPressed: () => _soon(context, 'Rules come in Stage 7'),
              ),
              const SizedBox(height: 16),
              const Text('3–10 players',
                  style: TextStyle(fontSize: 13, color: AppColors.muted)),
            ],
          ),
        ),
      ),
    );
  }
}
