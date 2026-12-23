import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../widgets/muzz_buttons.dart';
import 'lan_menu_screen.dart';
import 'offline_setup_screen.dart';

class PlayModeScreen extends StatelessWidget {
  const PlayModeScreen({super.key});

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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SquareIconButton(
                    icon: Icons.arrow_back_ios_new,
                    tooltip: 'Back',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 14),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Play',
                          style: TextStyle(
                              fontSize: 20, fontWeight: FontWeight.w700)),
                      Text('Choose how to play',
                          style: TextStyle(
                              fontSize: 13, color: AppColors.muted)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 28),
              ModeCard(
                title: 'PLAY ONLINE',
                subtitle: 'Rooms with real players, 3–10',
                accent: AppColors.gold,
                onTap: () => _soon(context, 'Online play comes in Stage 9'),
              ),
              const SizedBox(height: 14),
              ModeCard(
                title: 'PLAY VIA LAN',
                subtitle: 'Same Wi-Fi or hotspot, no internet',
                accent: AppColors.blue,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const LanMenuScreen()),
                ),
              ),
              const SizedBox(height: 14),
              ModeCard(
                title: 'PLAY OFFLINE',
                subtitle: 'You and AI players',
                accent: AppColors.muted,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                      builder: (_) => const OfflineSetupScreen()),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
