import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../game_logic/game_config.dart';
import '../models/game_player.dart';
import '../models/player_profile.dart';
import '../services/offline/ai_players.dart';
import '../services/profile_storage.dart';
import '../widgets/muzz_buttons.dart';
import 'offline_game_screen.dart';

class OfflineSetupScreen extends StatefulWidget {
  const OfflineSetupScreen({super.key});

  @override
  State<OfflineSetupScreen> createState() => _OfflineSetupScreenState();
}

class _OfflineSetupScreenState extends State<OfflineSetupScreen> {
  PlayerProfile? _profile;
  bool _loading = true;
  int _players = 5;
  int _rounds = 5;

  @override
  void initState() {
    super.initState();
    ProfileStorage.load().then((p) {
      if (!mounted) return;
      setState(() {
        _profile = p;
        _loading = false;
      });
    });
  }

  void _start() {
    final me = _profile;
    if (me == null) return;
    final ai = AiPlayers.create(
      count: _players - 1,
      humanName: me.name,
      humanColorIndex: me.colorIndex,
    );
    final all = [
      GamePlayer(
        id: 'you',
        name: me.name,
        colorIndex: me.colorIndex,
        isHuman: true,
      ),
      ...ai,
    ];
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OfflineGameScreen(players: all, totalRounds: _rounds),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final counts = [
      for (int n = GameConfig.minPlayers; n <= GameConfig.maxPlayers; n++) n
    ];
    return Scaffold(
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : Padding(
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
                            Text('Play Offline',
                                style: TextStyle(
                                    fontSize: 20, fontWeight: FontWeight.w700)),
                            Text('You and AI players',
                                style: TextStyle(
                                    fontSize: 13, color: AppColors.muted)),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Total players (including you)',
                                style: TextStyle(
                                    fontSize: 13, color: AppColors.muted)),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                for (final n in counts)
                                  _OptionChip(
                                    label: '$n',
                                    selected: n == _players,
                                    onTap: () => setState(() => _players = n),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 28),
                            const Text('Number of rounds',
                                style: TextStyle(
                                    fontSize: 13, color: AppColors.muted)),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                for (final r in GameConfig.roundOptions)
                                  _OptionChip(
                                    label: '$r Rounds',
                                    selected: r == _rounds,
                                    onTap: () => setState(() => _rounds = r),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_profile == null)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: Text('Please create your profile first.',
                            style: TextStyle(color: AppColors.gold)),
                      ),
                    GoldButton(
                      label: 'START GAME',
                      onPressed: () {
                        if (_profile == null) {
                          Navigator.of(context).pop();
                          return;
                        }
                        _start();
                      },
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _OptionChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _OptionChip(
      {required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        constraints: const BoxConstraints(minWidth: 56, minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.gold : AppColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: selected ? AppColors.gold : AppColors.border),
        ),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: selected ? AppColors.navy : AppColors.cream,
            ),
          ),
        ),
      ),
    );
  }
}
