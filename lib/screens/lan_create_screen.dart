import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../game_logic/game_config.dart';
import '../models/player_profile.dart';
import '../services/lan/lan_host.dart';
import '../services/lan/lan_protocol.dart';
import '../services/profile_storage.dart';
import '../widgets/muzz_buttons.dart';
import 'lan_waiting_room_screen.dart';

class LanCreateScreen extends StatefulWidget {
  const LanCreateScreen({super.key});

  @override
  State<LanCreateScreen> createState() => _LanCreateScreenState();
}

class _LanCreateScreenState extends State<LanCreateScreen> {
  PlayerProfile? _profile;
  bool _loading = true;
  bool _busy = false;
  String? _error;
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

  Future<void> _create() async {
    final profile = _profile;
    if (profile == null) {
      setState(() => _error = 'Please create your profile first.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final me = LanPlayer(
      id: LanProtocol.newPlayerId(),
      name: profile.name,
      colorIndex: profile.colorIndex,
    );
    final host = LanHost(
      roomId: LanProtocol.newRoomId(),
      maxPlayers: _players,
      rounds: _rounds,
      me: me,
    );
    try {
      await host.start();
    } catch (_) {
      await host.leave();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error =
            'Could not open the room. Close other rooms on this phone and try again.';
      });
      return;
    }
    if (!mounted) {
      await host.leave();
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => LanWaitingRoomScreen(connection: host),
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
                        const Text('Create Room',
                            style: TextStyle(
                                fontSize: 20, fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Number of players',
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
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(_error!,
                            style: const TextStyle(color: Color(0xFFE5484D))),
                      ),
                    const SizedBox(height: 8),
                    Opacity(
                      opacity: _busy ? 0.5 : 1,
                      child: IgnorePointer(
                        ignoring: _busy,
                        child: GoldButton(
                          label: _busy ? 'OPENING…' : 'CREATE ROOM',
                          onPressed: _create,
                        ),
                      ),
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
          border:
              Border.all(color: selected ? AppColors.gold : AppColors.border),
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
