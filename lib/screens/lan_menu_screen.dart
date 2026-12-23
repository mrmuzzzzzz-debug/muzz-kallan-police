import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../widgets/muzz_buttons.dart';
import 'lan_create_screen.dart';
import 'lan_join_screen.dart';

class LanMenuScreen extends StatelessWidget {
  const LanMenuScreen({super.key});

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
                      Text('Play via LAN',
                          style: TextStyle(
                              fontSize: 20, fontWeight: FontWeight.w700)),
                      Text('Same Wi-Fi or hotspot, no internet',
                          style: TextStyle(
                              fontSize: 13, color: AppColors.muted)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 28),
              ModeCard(
                title: 'CREATE ROOM',
                subtitle: 'You are the host',
                accent: AppColors.gold,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const LanCreateScreen()),
                ),
              ),
              const SizedBox(height: 14),
              ModeCard(
                title: 'JOIN ROOM',
                subtitle: 'Enter the Room ID of your friend',
                accent: AppColors.blue,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const LanJoinScreen()),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
