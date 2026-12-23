import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme/app_theme.dart';
import '../game_logic/game_config.dart';
import '../services/lan/lan_protocol.dart';
import '../widgets/muzz_buttons.dart';
import '../widgets/player_shirt_icon.dart';
import 'lan_game_screen.dart';

class LanWaitingRoomScreen extends StatefulWidget {
  final LanConnection connection;
  const LanWaitingRoomScreen({super.key, required this.connection});

  @override
  State<LanWaitingRoomScreen> createState() => _LanWaitingRoomScreenState();
}

class _LanWaitingRoomScreenState extends State<LanWaitingRoomScreen> {
  bool _leaving = false;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    widget.connection.lobby.addListener(_onLobbyChanged);
  }

  @override
  void dispose() {
    widget.connection.lobby.removeListener(_onLobbyChanged);
    super.dispose();
  }

  /// When the host starts the game, every phone opens the game screen.
  void _onLobbyChanged() {
    final s = widget.connection.lobby.value;
    if (s.started && !_navigated && mounted) {
      _navigated = true;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => LanGameScreen(connection: widget.connection),
        ),
      );
    }
  }

  Future<void> _leave() async {
    if (_leaving) return;
    _leaving = true;
    await widget.connection.leave();
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  void _copy(String roomId) {
    Clipboard.setData(ClipboardData(text: roomId));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Room ID copied')));
  }

  Future<void> _onStart(LobbyState s) async {
    if (!s.isFull) {
      final empty = s.maxPlayers - s.players.length;
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.card,
          title: Text('Start with ${s.players.length} players?'),
          content: Text(
              '$empty empty slot(s) will be closed and nobody else can join.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Wait'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Start now'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    await widget.connection.startGame();
  }

  Widget _chip(String text, {bool filled = true}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: filled ? AppColors.blue : AppColors.card,
        borderRadius: BorderRadius.circular(999),
        border: filled ? null : Border.all(color: AppColors.border),
      ),
      child: Text(text,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }

  /// Gold round badge with a person symbol: "this is you".
  Widget _meBadge() {
    return Semantics(
      label: 'You',
      child: Container(
        width: 24,
        height: 24,
        decoration: const BoxDecoration(
          color: AppColors.gold,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.person, size: 16, color: AppColors.navy),
      ),
    );
  }

  Widget _slot(LanPlayer? p, LobbyState s) {
    if (p == null) {
      return Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: const Row(
          children: [
            Icon(Icons.hourglass_empty, size: 22, color: AppColors.muted),
            SizedBox(width: 12),
            Text('Waiting…',
                style: TextStyle(fontSize: 15, color: AppColors.muted)),
          ],
        ),
      );
    }
    final isMe = p.id == s.myId;
    final isHost = p.id == s.hostId;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: isMe ? AppColors.gold : AppColors.border,
            width: isMe ? 2 : 1),
      ),
      child: Row(
        children: [
          PlayerShirtIcon(color: p.shirt.color, size: 28),
          const SizedBox(width: 12),
          Flexible(
            child: Text(p.name,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600)),
          ),
          if (isMe) ...[
            const SizedBox(width: 8),
            _meBadge(),
          ],
          const Spacer(),
          if (isHost) _chip('Host', filled: false),
        ],
      ),
    );
  }

  String _status(LobbyState s) {
    if (s.lost) return s.message ?? 'Connection lost.';
    if (s.started) return 'Starting the game…';
    if (!s.canStart) {
      return 'Waiting for at least ${GameConfig.minPlayers} players '
          '(${s.players.length}/${s.maxPlayers} joined).';
    }
    if (s.isFull) {
      return s.iAmHost
          ? 'Everyone is here. You can start the game.'
          : 'Waiting for the host to start the game.';
    }
    return s.iAmHost
        ? 'You can start now, or wait for more players '
            '(${s.players.length}/${s.maxPlayers}).'
        : 'Waiting for the host to start the game…';
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        body: SafeArea(
          child: ValueListenableBuilder<LobbyState>(
            valueListenable: widget.connection.lobby,
            builder: (context, s, _) {
              final slots = [
                for (int i = 0; i < s.maxPlayers; i++)
                  i < s.players.length ? s.players[i] : null
              ];

              return Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        SquareIconButton(
                          icon: Icons.arrow_back_ios_new,
                          tooltip: 'Leave room',
                          onPressed: _leave,
                        ),
                        const SizedBox(width: 14),
                        const Text('Waiting Room',
                            style: TextStyle(
                                fontSize: 20, fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Room ID',
                                    style: TextStyle(
                                        fontSize: 13, color: AppColors.muted)),
                                Text(s.roomId,
                                    style: const TextStyle(
                                        fontSize: 30,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 2,
                                        color: AppColors.gold)),
                                if (s.iAmHost && s.hostAddress.isNotEmpty)
                                  Text('Host address: ${s.hostAddress}',
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.muted)),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () => _copy(s.roomId),
                            child: const Text('Copy'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _chip('${s.rounds} Rounds'),
                        _chip('Players ${s.players.length}/${s.maxPlayers}',
                            filled: false),
                        _chip(s.lost ? 'Disconnected' : 'Connected',
                            filled: false),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: s.maxPlayers == 0
                          ? const Center(child: CircularProgressIndicator())
                          : ListView(
                              children: [for (final p in slots) _slot(p, s)],
                            ),
                    ),
                    const SizedBox(height: 8),
                    Text(_status(s),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.gold)),
                    const SizedBox(height: 14),
                    if (s.lost)
                      GoldButton(label: 'BACK', onPressed: _leave)
                    else if (s.iAmHost && !s.started)
                      Opacity(
                        opacity: s.canStart ? 1 : 0.35,
                        child: IgnorePointer(
                          ignoring: !s.canStart,
                          child: GoldButton(
                            label: 'START GAME',
                            onPressed: () => _onStart(s),
                          ),
                        ),
                      )
                    else
                      SoftButton(label: 'LEAVE ROOM', onPressed: _leave),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
