import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../core/constants/app_images.dart';
import '../core/theme/app_theme.dart';
import '../game_logic/game_engine.dart';
import '../models/game_player.dart';
import '../models/role.dart';
import '../models/round_result.dart';
import '../services/offline/ai_players.dart';
import '../widgets/card_table.dart';
import '../widgets/muzz_buttons.dart';
import '../widgets/player_shirt_icon.dart';
import '../widgets/role_image.dart';
import '../widgets/sprite_image.dart';

enum _Phase {
  roundIntro,
  pickCard,
  roleReveal,
  policeReveal,
  guess,
  result,
  roundScore,
  finalBoard,
}

class OfflineGameScreen extends StatefulWidget {
  final List<GamePlayer> players;
  final int totalRounds;

  const OfflineGameScreen({
    super.key,
    required this.players,
    required this.totalRounds,
  });

  @override
  State<OfflineGameScreen> createState() => _OfflineGameScreenState();
}

class _OfflineGameScreenState extends State<OfflineGameScreen> {
  static const String _me = 'you';

  /// How long your secret role stays on screen before the police appears.
  static const Duration _roleShowTime = Duration(seconds: 10);

  /// How long the police is shown before the next step starts by itself.
  static const Duration _policeShowTime = Duration(seconds: 3);

  final Random _rnd = Random();
  late final GameEngine _engine;

  _Phase _phase = _Phase.roundIntro;
  List<PickEvent> _picks = [];
  bool _tableReady = false;
  int? _myCard;
  bool _busy = false;
  Timer? _timer;
  String? _selectedGuess;
  RoundResult? _result;

  int get _count => widget.players.length;

  GamePlayer _player(String id) =>
      widget.players.firstWhere((p) => p.id == id);

  @override
  void initState() {
    super.initState();
    _engine = GameEngine(
      playerIds: widget.players.map((p) => p.id).toList(),
      totalRounds: widget.totalRounds,
    );
    _prepareRound();
    _scheduleCardPhase();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // ---------- Round flow ----------

  void _prepareRound() {
    _engine.startRound();
    _phase = _Phase.roundIntro;
    _picks = [];
    _tableReady = false;
    _myCard = null;
    _busy = false;
    _selectedGuess = null;
    _result = null;
  }

  void _scheduleCardPhase() {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 1600), () {
      if (!mounted) return;
      setState(() => _phase = _Phase.pickCard);
    });
  }

  void _nextRound() {
    setState(_prepareRound);
    _scheduleCardPhase();
  }

  Future<void> _onPickCard(int index) async {
    if (_busy) return;
    final me = _player(_me);
    setState(() {
      _busy = true;
      _myCard = index;
      _picks.add(PickEvent(card: index, name: me.name, color: me.shirt.color));
    });

    final ai = widget.players.where((p) => !p.isHuman).toList();
    for (final p in ai) {
      await Future.delayed(const Duration(milliseconds: 1100));
      if (!mounted) return;
      final taken = _picks.map((e) => e.card).toSet();
      final free = [
        for (int i = 0; i < _count; i++)
          if (!taken.contains(i)) i
      ];
      final card = free[_rnd.nextInt(free.length)];
      setState(() => _picks
          .add(PickEvent(card: card, name: p.name, color: p.shirt.color)));
    }
    await Future.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;
    setState(() {
      _phase = _Phase.roleReveal;
      _busy = false;
    });
    // Show the secret role for 10 seconds, then the police comes by itself.
    _timer?.cancel();
    _timer = Timer(_roleShowTime, _showPolice);
  }

  void _showPolice() {
    if (!mounted) return;
    setState(() => _phase = _Phase.policeReveal);
    _timer?.cancel();
    _timer = Timer(_policeShowTime, _afterPoliceReveal);
  }

  void _afterPoliceReveal() {
    if (!mounted) return;
    final police = _engine.policeId;
    if (police == _me) {
      setState(() => _phase = _Phase.guess);
      return;
    }
    final candidates = widget.players
        .map((p) => p.id)
        .where((id) => id != police)
        .toList();
    final guess = AiPlayers.chooseGuess(candidates, _rnd);
    final r = _engine.submitGuess(byPlayerId: police, guessId: guess);
    setState(() {
      _result = r;
      _phase = _Phase.result;
    });
  }

  void _submitMyGuess() {
    final g = _selectedGuess;
    if (g == null) return;
    final r = _engine.submitGuess(byPlayerId: _me, guessId: g);
    setState(() {
      _result = r;
      _phase = _Phase.result;
    });
  }

  // ---------- Small helpers ----------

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

  Widget _tile(
    GamePlayer p, {
    bool selected = false,
    VoidCallback? onTap,
    String? sub,
    Widget? trailing,
    Widget? leading,
  }) {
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
                color: selected ? AppColors.gold : AppColors.border,
                width: selected ? 2 : 1,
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
                      Text(
                        p.isHuman ? '${p.name} (You)' : p.name,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600),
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

  // ---------- Phases ----------

  Widget _roundIntro() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('ROUND ${_engine.currentRound}',
              style: const TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w800,
                  color: AppColors.gold)),
          const SizedBox(height: 8),
          Text('of ${widget.totalRounds}  •  $_count players',
              style: const TextStyle(fontSize: 14, color: AppColors.muted)),
        ],
      ),
    );
  }

  Widget _pickCard() {
    final hint = !_tableReady
        ? 'Cards are being shuffled…'
        : (_myCard == null
            ? 'Tap one card. Your role stays secret.'
            : 'Others are picking…');
    return Column(
      children: [
        _heading('ROUND ${_engine.currentRound}', 'Pick a paper card'),
        const SizedBox(height: 16),
        CardTable(
          count: _count,
          picks: _picks,
          myCard: _myCard,
          onPick: _onPickCard,
          onReady: () {
            if (mounted) setState(() => _tableReady = true);
          },
          height: 360,
        ),
        const SizedBox(height: 14),
        Text('Picked ${_picks.length} / $_count',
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
                for (final e in _picks)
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

  Widget _roleReveal() {
    final role = _engine.roleOf(_me);
    final variant = _engine.currentRound % 2;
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
                  RoleImage(role: role, variant: variant, width: 190),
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

  Widget _policeReveal() {
    final police = _player(_engine.policeId);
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

  Widget _guess() {
    final others = widget.players.where((p) => p.id != _me).toList();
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
            child: Text('You chose: ${_player(selected).name}',
                style: const TextStyle(
                    fontWeight: FontWeight.w600, color: AppColors.gold)),
          ),
        _gold('CONTINUE', selected == null ? null : _submitMyGuess),
      ],
    );
  }

  Widget _resultView() {
    final r = _result!;
    final kallan = _player(r.kallanId);
    final police = _player(r.policeId);
    final accused = _player(r.policeGuessId);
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
        _gold('CONTINUE', () => setState(() => _phase = _Phase.roundScore)),
      ],
    );
  }

  Widget _roundScore() {
    final r = _result!;
    final totals = _engine.totals;
    final sorted = widget.players.toList()
      ..sort((a, b) => totals[b.id]!.compareTo(totals[a.id]!));

    int prajaSeen = 0;
    final rows = <Widget>[];
    for (final p in sorted) {
      final role = r.roles[p.id]!;
      int variant = 0;
      if (role == Role.praja) {
        variant = prajaSeen % 2;
        prajaSeen++;
      }
      rows.add(
        _tile(
          p,
          sub: '${role.malayalam} • ${role.english}',
          leading: RoleImage(role: role, variant: variant, width: 44),
          trailing: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('+${r.points[p.id]}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, color: AppColors.gold)),
              Text('Total ${totals[p.id]}',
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
        _gold(
          _engine.isFinished ? 'FINAL LEADERBOARD' : 'NEXT ROUND',
          _engine.isFinished
              ? () => setState(() => _phase = _Phase.finalBoard)
              : _nextRound,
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

  /// Points of one player in every round, for example "R1: 500   R2: 0".
  String _roundSummary(String id) {
    final parts = <String>[];
    for (final r in _engine.results) {
      parts.add('R${r.roundNumber}: ${r.points[id]}');
    }
    return parts.join('   ');
  }

  Widget _finalBoard() {
    final ranking = _engine.ranking();
    return Column(
      children: [
        _heading('FINAL LEADERBOARD', 'After ${widget.totalRounds} rounds'),
        const SizedBox(height: 20),
        Expanded(
          child: ListView(
            children: [
              for (final rp in ranking)
                _tile(
                  _player(rp.playerId),
                  selected: rp.rank == 1,
                  sub: _roundSummary(rp.playerId),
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
        GoldButton(
            label: 'PLAY AGAIN',
            onPressed: () => Navigator.of(context).pop()),
        const SizedBox(height: 12),
        SoftButton(
            label: 'MAIN MENU',
            onPressed: () =>
                Navigator.of(context).popUntil((route) => route.isFirst)),
      ],
    );
  }

  Widget _body() {
    switch (_phase) {
      case _Phase.roundIntro:
        return _roundIntro();
      case _Phase.pickCard:
        return _pickCard();
      case _Phase.roleReveal:
        return _roleReveal();
      case _Phase.policeReveal:
        return _policeReveal();
      case _Phase.guess:
        return _guess();
      case _Phase.result:
        return _resultView();
      case _Phase.roundScore:
        return _roundScore();
      case _Phase.finalBoard:
        return _finalBoard();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: KeyedSubtree(
              key: ValueKey('${_engine.currentRound}-${_phase.name}'),
              child: _body(),
            ),
          ),
        ),
      ),
    );
  }
}
