import 'package:flutter/material.dart';
import '../core/constants/app_images.dart';
import '../core/theme/app_theme.dart';
import '../models/role.dart';
import '../services/lan/lan_protocol.dart';
import '../widgets/card_table.dart';
import '../widgets/muzz_buttons.dart';
import '../widgets/player_shirt_icon.dart';
import '../widgets/role_image.dart';
import '../widgets/sprite_image.dart';

/// The game screen for LAN play (same for the host and the other phones).
class LanGameScreen extends StatefulWidget {
  final LanConnection connection;
  const LanGameScreen({super.key, required this.connection});

  @override
  State<LanGameScreen> createState() => _LanGameScreenState();
}

class _LanGameScreenState extends State<LanGameScreen> {
  bool _tableReady = false;
  int _roundSeen = -1;
  String? _selectedGuess;
  int _guessSentRound = -1;
  bool _leaving = false;

  LanConnection get _c => widget.connection;
  String get _me => _c.lobby.value.myId;

  // ---------- Leaving ----------

  Future<void> _leave() async {
    if (_leaving) return;
    _leaving = true;
    await _c.leave();
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _confirmLeave() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        title: const Text('Leave the game?'),
        content: Text(_c.isHost
            ? 'You are the host. The room will close for everyone.'
            : 'The game goes on without you.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Stay'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    if (ok == true) _leave();
  }

  // ---------- Helpers ----------

  LanPlayer _player(GameView v, String id) {
    return v.players.firstWhere(
      (p) => p.id == id,
      orElse: () => v.players.first,
    );
  }

  Widget _gold(String label, VoidCallback? onPressed) {
    return Opacity(
      opacity: onPressed == null ? 0.35 : 1,
      child: IgnorePointer(
        ignoring: onPressed == null,
        child: GoldButton(label: label, onPressed: onPressed ?? () {}),
      ),
    );
  }

  Widget _heading(String title, [String? sub]) {
    return Column(
      children: [
        Text(title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
        if (sub != null) ...[
          const SizedBox(height: 6),
          Text(sub,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: AppColors.muted)),
        ],
      ],
    );
  }

  Widget _meBadge() {
    return Semantics(
      label: 'You',
      child: Container(
        width: 22,
        height: 22,
        decoration: const BoxDecoration(
          color: AppColors.gold,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.person, size: 15, color: AppColors.navy),
      ),
    );
  }

  Widget _tile(
    LanPlayer p, {
    bool selected = false,
    VoidCallback? onTap,
    String? sub,
    Widget? trailing,
    Widget? leading,
  }) {
    final isMe = p.id == _me;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: (selected || isMe) ? AppColors.gold : AppColors.border,
                width: (selected || isMe) ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                if (leading != null) ...[leading, const SizedBox(width: 12)],
                PlayerShirtIcon(color: p.shirt.color, size: 30),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(p.name,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600)),
                          ),
                          if (isMe) ...[
                            const SizedBox(width: 8),
                            _meBadge(),
                          ],
                        ],
                      ),
                      if (sub != null)
                        Text(sub,
                            style: const TextStyle(
                                fontSize: 13, color: AppColors.muted)),
                    ],
                  ),
                ),
                if (trailing != null) trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _notice(String text) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, color: AppColors.gold)),
          const SizedBox(height: 24),
          GoldButton(label: 'BACK TO MENU', onPressed: _leave),
        ],
      ),
    );
  }

  // ---------- Phases ----------

  Widget _roundIntro(GameView v) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('ROUND ${v.round}',
              style: const TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w800,
                  color: AppColors.gold)),
          const SizedBox(height: 8),
          Text('of ${v.totalRounds}  •  ${v.players.length} players',
              style: const TextStyle(fontSize: 14, color: AppColors.muted)),
        ],
      ),
    );
  }

  Widget _pickCard(GameView v) {
    int? myCard;
    for (final p in v.picks) {
      if (p.by == _me) myCard = p.card;
    }
    final events = [
      for (final p in v.picks)
        PickEvent(
          card: p.card,
          name: _player(v, p.by).name,
          color: _player(v, p.by).shirt.color,
        )
    ];
    final hint = !_tableReady
        ? 'Cards are being shuffled…'
        : (myCard == null
            ? 'Tap one card. Your role stays secret.'
            : 'Others are picking…');
    return Column(
      children: [
        _heading('ROUND ${v.round}', 'Pick a paper card'),
        const SizedBox(height: 16),
        CardTable(
          count: v.players.length,
          picks: events,
          myCard: myCard,
          onPick: (card) => _c.pickCard(card),
          onReady: () {
            if (mounted) setState(() => _tableReady = true);
          },
          height: 360,
        ),
        const SizedBox(height: 14),
        Text('Picked ${v.picks.length} / ${v.players.length}',
            style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(hint,
            style: const TextStyle(fontSize: 13, color: AppColors.muted)),
        const SizedBox(height: 10),
        Expanded(
          child: SingleChildScrollView(
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 6,
              children: [
                for (final e in events)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PlayerShirtIcon(color: e.color, size: 18),
                      const SizedBox(width: 4),
                      Text(e.name,
                          style: const TextStyle(
                              fontSize: 13, color: AppColors.cream)),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _roleReveal(GameView v) {
    final roleName = v.myRole;
    if (roleName == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final role = Role.values.byName(roleName);
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Your secret role',
                style: TextStyle(fontSize: 14, color: AppColors.muted)),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 24),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.gold, width: 2),
              ),
              child: Column(
                children: [
                  RoleImage(role: role, variant: v.round % 2, width: 190),
                  const SizedBox(height: 12),
                  Text(role.malayalam,
                      style: const TextStyle(
                          fontSize: 38,
                          fontWeight: FontWeight.w700,
                          color: AppColors.gold)),
                  const SizedBox(height: 4),
                  Text(role.english,
                      style: const TextStyle(
                          fontSize: 16, color: AppColors.muted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _policeReveal(GameView v) {
    final id = v.policeId;
    if (id == null) return const Center(child: CircularProgressIndicator());
    final police = _player(v, id);
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _heading('POLICE', 'This player is the Police'),
            const SizedBox(height: 18),
            RoleImage(role: Role.police, width: 180),
            const SizedBox(height: 16),
            _tile(police,
                selected: true,
                sub: police.id == _me ? 'You are the Police' : null,
                leading: const Icon(Icons.shield_outlined,
                    color: AppColors.blue, size: 28)),
          ],
        ),
      ),
    );
  }

  Widget _guess(GameView v) {
    final policeId = v.policeId;
    if (policeId == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final police = _player(v, policeId);

    // Everybody except the police waits.
    if (policeId != _me) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RoleImage(role: Role.police, width: 150),
            const SizedBox(height: 16),
            Text('${police.name} is choosing the Kallan…',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, color: AppColors.gold)),
          ],
        ),
      );
    }

    final sent = _guessSentRound == v.round;
    if (sent) {
      return const Center(
        child: Text('Waiting for the result…',
            style: TextStyle(fontSize: 16, color: AppColors.muted)),
      );
    }

    final others = v.players.where((p) => p.id != _me).toList();
    final selected = _selectedGuess;
    return Column(
      children: [
        _heading('You are Police', 'Who is the Kallan?'),
        const SizedBox(height: 20),
        Expanded(
          child: ListView(
            children: [
              for (final p in others)
                _tile(p,
                    selected: p.id == selected,
                    onTap: () => setState(() => _selectedGuess = p.id)),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (selected != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text('You chose: ${_player(v, selected).name}',
                style: const TextStyle(
                    fontWeight: FontWeight.w600, color: AppColors.gold)),
          ),
        _gold('CONTINUE', selected == null
            ? null
            : () {
                _c.submitGuess(selected);
                setState(() => _guessSentRound = v.round);
              }),
      ],
    );
  }

  Widget _resultView(GameView v) {
    final r = v.summary;
    if (r == null) return const Center(child: CircularProgressIndicator());
    final kallan = _player(v, r.kallanId);
    final police = _player(v, r.policeId);
    final accused = _player(v, r.guessId);
    final width = MediaQuery.of(context).size.width - 48;
    return Column(
      children: [
        const Spacer(),
        Semantics(
          label: r.caught ? 'Kallan caught' : 'Kallan escaped',
          child: SpriteImage(
            sprite: r.caught ? AppImages.caught : AppImages.escaped,
            width: width,
          ),
        ),
        const SizedBox(height: 8),
        Text('${police.name} accused ${accused.name}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: AppColors.muted)),
        const SizedBox(height: 16),
        _tile(kallan,
            selected: true,
            sub: 'was the Kallan',
            leading: RoleImage(role: Role.kallan, width: 52)),
        const Spacer(),
      ],
    );
  }

  Widget _roundScore(GameView v) {
    final r = v.summary;
    if (r == null) return const Center(child: CircularProgressIndicator());
    final sorted = v.players.toList()
      ..sort((a, b) => (v.totals[b.id] ?? 0).compareTo(v.totals[a.id] ?? 0));
    final isLast = v.round >= v.totalRounds;

    int prajaSeen = 0;
    final rows = <Widget>[];
    for (final p in sorted) {
      final roleName = r.roles[p.id];
      Role? role;
      if (roleName != null) role = Role.values.byName(roleName);
      int variant = 0;
      if (role == Role.praja) {
        variant = prajaSeen % 2;
        prajaSeen++;
      }
      rows.add(
        _tile(
          p,
          sub: role == null ? null : '${role.malayalam} • ${role.english}',
          leading: role == null
              ? null
              : RoleImage(role: role, variant: variant, width: 44),
          trailing: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('+${r.points[p.id] ?? 0}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, color: AppColors.gold)),
              Text('Total ${v.totals[p.id] ?? 0}',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.muted)),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        _heading('ROUND ${r.roundNumber} RESULTS'),
        const SizedBox(height: 20),
        Expanded(child: ListView(children: rows)),
        const SizedBox(height: 8),
        if (_c.isHost)
          _gold(isLast ? 'FINAL LEADERBOARD' : 'NEXT ROUND', _c.nextRound)
        else
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text('Waiting for the host…',
                style: TextStyle(fontSize: 14, color: AppColors.muted)),
          ),
      ],
    );
  }

  Color _rankColor(int rank) {
    switch (rank) {
      case 1:
        return AppColors.gold;
      case 2:
        return const Color(0xFFC0C8D8);
      case 3:
        return const Color(0xFFCD7F32);
      default:
        return AppColors.border;
    }
  }

  String _roundSummary(GameView v, String id) {
    final parts = <String>[];
    for (int i = 0; i < v.history.length; i++) {
      parts.add('R${i + 1}: ${v.history[i][id] ?? 0}');
    }
    return parts.join('   ');
  }

  Widget _finalBoard(GameView v) {
    return Column(
      children: [
        _heading('FINAL LEADERBOARD', 'After ${v.totalRounds} rounds'),
        const SizedBox(height: 20),
        Expanded(
          child: ListView(
            children: [
              for (final rp in v.ranking)
                _tile(
                  _player(v, rp.id),
                  selected: rp.rank == 1,
                  sub: _roundSummary(v, rp.id),
                  leading: Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _rankColor(rp.rank),
                      shape: BoxShape.circle,
                    ),
                    child: Text('${rp.rank}',
                        style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: rp.rank <= 3
                                ? AppColors.navy
                                : AppColors.cream)),
                  ),
                  trailing: Text('${rp.total}',
                      style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.gold)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        GoldButton(label: 'MAIN MENU', onPressed: _leave),
      ],
    );
  }

  Widget _phaseView(GameView v) {
    switch (v.phase) {
      case LanPhase.roundIntro:
        return _roundIntro(v);
      case LanPhase.pickCard:
        return _pickCard(v);
      case LanPhase.roleReveal:
        return _roleReveal(v);
      case LanPhase.policeReveal:
        return _policeReveal(v);
      case LanPhase.guess:
        return _guess(v);
      case LanPhase.result:
        return _resultView(v);
      case LanPhase.roundScore:
        return _roundScore(v);
      case LanPhase.finalBoard:
        return _finalBoard(v);
      case LanPhase.ended:
        return _notice(v.message ?? 'The game ended.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ListenableBuilder(
              listenable: Listenable.merge([_c.game, _c.lobby]),
              builder: (context, _) {
                final v = _c.game.value;
                final lobby = _c.lobby.value;

                if (lobby.lost && v.phase != LanPhase.finalBoard) {
                  return _notice(lobby.message ?? 'Connection lost.');
                }
                if (v.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }

                // A new round starts: reset what belongs to one round.
                if (_roundSeen != v.round) {
                  _roundSeen = v.round;
                  _tableReady = false;
                  _selectedGuess = null;
                }

                return AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: KeyedSubtree(
                    key: ValueKey('${v.round}-${v.phase.name}'),
                    child: _phaseView(v),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
