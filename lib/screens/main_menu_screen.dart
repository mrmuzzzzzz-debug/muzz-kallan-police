import 'package:flutter/material.dart';
import '../core/constants/app_info.dart';
import '../core/theme/app_theme.dart';
import '../models/player_profile.dart';
import '../services/profile_storage.dart';
import '../widgets/muzz_buttons.dart';
import '../widgets/player_shirt_icon.dart';
import 'play_mode_screen.dart';
import 'profile_screen.dart';
import 'rules_screen.dart';
import 'settings_screen.dart';

class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({super.key});

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen> {
  PlayerProfile? _profile;

  @override
  void initState() {
    super.initState();
    _refreshProfile();
  }

  Future<void> _refreshProfile() async {
    final p = await ProfileStorage.load();
    if (!mounted) return;
    setState(() => _profile = p);
  }

  void _soon(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _openProfile() async {
    await Navigator.of(context).push<PlayerProfile>(
      MaterialPageRoute(builder: (_) => const ProfileScreen()),
    );
    _refreshProfile();
  }

  Future<void> _onPlay() async {
    var profile = _profile ?? await ProfileStorage.load();
    if (profile == null) {
      if (!mounted) return;
      _soon('Create your profile first');
      profile = await Navigator.of(context).push<PlayerProfile>(
        MaterialPageRoute(builder: (_) => const ProfileScreen()),
      );
      _refreshProfile();
      if (profile == null) return;
    }
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const PlayModeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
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
                    onPressed: _openProfile,
                  ),
                  SquareIconButton(
                    icon: Icons.settings_outlined,
                    tooltip: 'Settings',
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const SettingsScreen()),
                    ),
                  ),
                ],
              ),
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.masks, size: 44, color: AppColors.gold),
                          SizedBox(width: 18),
                          Icon(Icons.shield_outlined,
                              size: 44, color: AppColors.blue),
                        ],
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        AppInfo.gameTitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          color: AppColors.gold,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text('by ${AppInfo.companyName}',
                          style:
                              TextStyle(fontSize: 14, color: AppColors.muted)),
                      if (profile != null) ...[
                        const SizedBox(height: 24),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            PlayerShirtIcon(
                                color: profile.shirt.color, size: 28),
                            const SizedBox(width: 10),
                            Text(profile.name,
                                style: const TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              GoldButton(label: 'PLAY', onPressed: _onPlay),
              const SizedBox(height: 14),
              SoftButton(
                label: 'RULES',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const RulesScreen()),
                ),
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
