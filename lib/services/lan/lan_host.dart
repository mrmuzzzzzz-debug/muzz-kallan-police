import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../../core/constants/shirt_colors.dart';
import '../../game_logic/game_config.dart';
import '../../game_logic/game_engine.dart';
import 'lan_network.dart';
import 'lan_protocol.dart';

/// The host phone: it keeps the room and runs all the game rules.
class LanHost implements LanConnection {
  final String roomId;
  final int maxPlayers;
  final int rounds;
  final LanPlayer _me;

  final List<LanPlayer> _players = [];
  final Map<String, WebSocket> _sockets = {};
  HttpServer? _server;
  RawDatagramSocket? _udp;
  String _address = '';
  bool _started = false;
  bool _closed = false;

  // ----- game -----
  final Random _rnd = Random();
  GameEngine? _engine;
  List<LanPlayer> _gamePlayers = [];
  LanPhase _phase = LanPhase.roundIntro;
  final List<PickInfo> _picks = [];
  RoundSummary? _summary;
  final Set<String> _gone = {};
  String? _endMessage;
  Timer? _timer;

  @override
  late final ValueNotifier<LobbyState> lobby;

  @override
  final ValueNotifier<GameView> game = ValueNotifier(const GameView());

  LanHost({
    required this.roomId,
    required this.maxPlayers,
    required this.rounds,
    required LanPlayer me,
  }) : _me = me {
    _players.add(me);
    lobby = ValueNotifier(_buildState());
  }

  @override
  bool get isHost => true;

  LobbyState _buildState() => LobbyState(
        roomId: roomId,
        maxPlayers: maxPlayers,
        rounds: rounds,
        players: List<LanPlayer>.unmodifiable(_players),
        myId: _me.id,
        hostId: _me.id,
        hostAddress: _address,
        started: _started,
      );

  /// Opens the room. Throws if the port is already in use.
  Future<void> start() async {
    _address = await LanNetwork.localIp() ?? '';
    _server = await HttpServer.bind(InternetAddress.anyIPv4, LanProtocol.wsPort);
    _server!.listen(_onRequest, onError: (_) {});
    try {
      final udp = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        LanProtocol.discoveryPort,
        reuseAddress: true,
      );
      _udp = udp;
      udp.listen(_onUdp);
    } catch (_) {
      // Automatic room search will not work, but typing the address still does.
    }
    _publish();
  }

  Future<void> _onRequest(HttpRequest req) async {
    if (WebSocketTransformer.isUpgradeRequest(req)) {
      try {
        final ws = await WebSocketTransformer.upgrade(req);
        ws.pingInterval = const Duration(seconds: 5);
        _onSocket(ws);
      } catch (_) {}
    } else {
      req.response.statusCode = HttpStatus.notFound;
      await req.response.close();
    }
  }

  void _onUdp(RawSocketEvent event) {
    if (event != RawSocketEvent.read) return;
    final udp = _udp;
    if (udp == null) return;
    final d = udp.receive();
    if (d == null) return;
    final text = utf8.decode(d.data, allowMalformed: true);
    if (text == '${LanProtocol.findPrefix}$roomId') {
      udp.send(
        utf8.encode('${LanProtocol.herePrefix}$roomId:${LanProtocol.wsPort}'),
        d.address,
        d.port,
      );
    }
  }

  void _onSocket(WebSocket ws) {
    String? pid;
    ws.listen(
      (data) {
        final msg = LanProtocol.decode(data);
        if (msg == null) return;
        final t = msg['t'];
        if (t == 'join') {
          pid = _onJoin(ws, msg);
        } else if (t == 'leave') {
          final id = pid;
          if (id != null) _removePlayer(id, ws);
          ws.close();
        } else if (t == 'pick') {
          final id = pid;
          if (id != null) _handlePick(id, msg['card']);
        } else if (t == 'guess') {
          final id = pid;
          if (id != null) _handleGuess(id, msg['id']);
        }
      },
      onDone: () {
        final id = pid;
        if (id != null) _removePlayer(id, ws);
      },
      onError: (_) {
        final id = pid;
        if (id != null) _removePlayer(id, ws);
      },
    );
  }

  void _reject(WebSocket ws, String reason) {
    try {
      ws.add(jsonEncode({'t': 'reject', 'reason': reason}));
    } catch (_) {}
    ws.close();
  }

  String? _onJoin(WebSocket ws, Map<String, dynamic> msg) {
    final room = (msg['room'] as String?)?.toUpperCase();
    final id = msg['id'] as String?;
    var name = ((msg['name'] as String?) ?? '').trim();
    final wantedColor = (msg['color'] as int?) ?? 0;

    if (room != roomId || id == null || id.isEmpty) {
      _reject(ws, 'Wrong Room ID');
      return null;
    }
    if (_started) {
      _reject(ws, 'The game has already started');
      return null;
    }
    final existingIndex = _players.indexWhere((p) => p.id == id);
    if (existingIndex == -1 && _players.length >= maxPlayers) {
      _reject(ws, 'Room is full');
      return null;
    }

    if (name.isEmpty) name = 'Player';
    if (name.length > 12) name = name.substring(0, 12);

    // The same phone joining again replaces its old entry (no duplicates).
    if (existingIndex != -1) {
      _players.removeAt(existingIndex);
      _sockets.remove(id)?.close();
    }

    // Unique name
    final takenNames = _players.map((p) => p.name.toLowerCase()).toSet();
    var finalName = name;
    var n = 2;
    while (takenNames.contains(finalName.toLowerCase())) {
      finalName = '$name $n';
      n++;
    }

    // Unique shirt colour
    final usedColors = _players.map((p) => p.colorIndex).toSet();
    var color = (wantedColor >= 0 && wantedColor < ShirtColors.all.length)
        ? wantedColor
        : 0;
    if (usedColors.contains(color)) {
      color = List<int>.generate(ShirtColors.all.length, (i) => i)
          .firstWhere((c) => !usedColors.contains(c));
    }

    _players.add(LanPlayer(id: id, name: finalName, colorIndex: color));
    _sockets[id] = ws;
    try {
      ws.add(jsonEncode(
          {'t': 'joined', 'you': id, 'name': finalName, 'color': color}));
    } catch (_) {}
    _publish();
    return id;
  }

  void _removePlayer(String id, WebSocket ws) {
    if (_closed) return;
    if (_sockets[id] != ws) return; // an old connection of the same phone
    _sockets.remove(id);
    if (!_started) {
      _players.removeWhere((p) => p.id == id);
      _publish();
    } else {
      _onPlayerGone(id);
    }
  }

  void _publish() {
    lobby.value = _buildState();
    final msg = jsonEncode({
      't': 'lobby',
      'room': roomId,
      'max': maxPlayers,
      'rounds': rounds,
      'host': _me.id,
      'started': _started,
      'players': _players.map((p) => p.toJson()).toList(),
    });
    for (final ws in _sockets.values) {
      try {
        ws.add(msg);
      } catch (_) {}
    }
  }

  // ---------------------------------------------------------------------
  // Game
  // ---------------------------------------------------------------------

  @override
  Future<void> startGame() async {
    // The game can start when at least 3 players are in the room.
    // After the start nobody else can join.
    if (_started || _players.length < GameConfig.minPlayers) return;
    _started = true;
    _publish();
    _beginGame();
  }

  void _beginGame() {
    _gamePlayers = List<LanPlayer>.of(_players);
    _engine = GameEngine(
      playerIds: _gamePlayers.map((p) => p.id).toList(),
      totalRounds: rounds,
    );
    _gone.clear();
    _startRound();
  }

  void _schedule(Duration d, VoidCallback action) {
    _timer?.cancel();
    _timer = Timer(d, () {
      if (_closed) return;
      action();
    });
  }

  void _startRound() {
    final e = _engine;
    if (e == null) return;
    e.startRound();
    _picks.clear();
    _summary = null;
    _phase = LanPhase.roundIntro;
    _publishGame();
    _schedule(const Duration(milliseconds: 1800), () {
      _phase = LanPhase.pickCard;
      _publishGame();
      _autoPick();
    });
  }

  void _handlePick(String id, dynamic cardRaw) {
    if (_phase != LanPhase.pickCard) return;
    if (cardRaw is! int) return;
    final card = cardRaw;
    if (card < 0 || card >= _gamePlayers.length) return;
    if (!_gamePlayers.any((p) => p.id == id)) return;
    if (_picks.any((p) => p.by == id)) return; // one card per player
    if (_picks.any((p) => p.card == card)) return; // card already taken
    _picks.add(PickInfo(card: card, by: id));
    _publishGame();

    if (_picks.length == _gamePlayers.length) {
      // Give the phones time to finish the hand animation.
      _schedule(const Duration(milliseconds: 2500), () {
        _phase = LanPhase.roleReveal;
        _publishGame();
        _schedule(const Duration(seconds: 10), _showPolice);
      });
    }
  }

  /// Players who left take a random card by themselves.
  void _autoPick() {
    if (_phase != LanPhase.pickCard) return;
    for (final p in _gamePlayers) {
      if (!_gone.contains(p.id)) continue;
      if (_picks.any((x) => x.by == p.id)) continue;
      final taken = _picks.map((x) => x.card).toSet();
      final free = [
        for (int i = 0; i < _gamePlayers.length; i++)
          if (!taken.contains(i)) i
      ];
      if (free.isEmpty) return;
      _handlePick(p.id, free[_rnd.nextInt(free.length)]);
    }
  }

  void _showPolice() {
    _phase = LanPhase.policeReveal;
    _publishGame();
    _schedule(const Duration(seconds: 3), () {
      _phase = LanPhase.guess;
      _publishGame();
      _autoGuess();
    });
  }

  /// If the police has left, a random guess is made.
  void _autoGuess() {
    final e = _engine;
    if (e == null || _phase != LanPhase.guess) return;
    final police = e.policeId;
    if (!_gone.contains(police)) return;
    final candidates =
        _gamePlayers.map((p) => p.id).where((id) => id != police).toList();
    _handleGuess(police, candidates[_rnd.nextInt(candidates.length)]);
  }

  void _handleGuess(String by, dynamic guessRaw) {
    final e = _engine;
    if (e == null || _phase != LanPhase.guess) return;
    if (guessRaw is! String) return;
    if (by != e.policeId) return; // only the police can guess
    if (guessRaw == by) return; // police cannot pick himself
    if (!_gamePlayers.any((p) => p.id == guessRaw)) return;

    final r = e.submitGuess(byPlayerId: by, guessId: guessRaw);
    _summary = RoundSummary(
      roundNumber: r.roundNumber,
      roles: r.roles.map((k, v) => MapEntry(k, v.name)),
      policeId: r.policeId,
      kallanId: r.kallanId,
      guessId: r.policeGuessId,
      caught: r.caught,
      points: Map<String, int>.of(r.points),
    );
    _phase = LanPhase.result;
    _publishGame();
    _schedule(const Duration(seconds: 6), () {
      _phase = LanPhase.roundScore;
      _publishGame();
    });
  }

  @override
  void pickCard(int card) => _handlePick(_me.id, card);

  @override
  void submitGuess(String playerId) => _handleGuess(_me.id, playerId);

  @override
  void nextRound() {
    final e = _engine;
    if (e == null || _phase != LanPhase.roundScore) return;
    if (e.isFinished) {
      _phase = LanPhase.finalBoard;
      _publishGame();
    } else {
      _startRound();
    }
  }

  void _onPlayerGone(String id) {
    if (_engine == null) return;
    _gone.add(id);
    final active = _gamePlayers.where((p) => !_gone.contains(p.id)).length;
    if (active < GameConfig.minPlayers && _phase != LanPhase.finalBoard) {
      _timer?.cancel();
      _phase = LanPhase.ended;
      _endMessage = 'Too few players are left, so the game ended.';
      _publishGame();
      return;
    }
    if (_phase == LanPhase.pickCard) _autoPick();
    if (_phase == LanPhase.guess) _autoGuess();
  }

  /// What one player is allowed to see.
  GameView _viewFor(String viewerId) {
    final e = _engine;
    if (e == null) return const GameView();

    final playing = _phase.index >= LanPhase.roundIntro.index &&
        _phase.index <= LanPhase.guess.index;

    String? myRole;
    if (playing) {
      try {
        myRole = e.roleOf(viewerId).name;
      } catch (_) {}
    }

    String? policeId;
    if (_phase == LanPhase.policeReveal || _phase == LanPhase.guess) {
      try {
        policeId = e.policeId;
      } catch (_) {}
    }

    final showSummary = _phase == LanPhase.result ||
        _phase == LanPhase.roundScore ||
        _phase == LanPhase.finalBoard;

    return GameView(
      phase: _phase,
      round: e.currentRound,
      totalRounds: rounds,
      players: _gamePlayers,
      picks: List<PickInfo>.of(_picks),
      myRole: myRole,
      policeId: policeId,
      summary: showSummary ? _summary : null,
      totals: Map<String, int>.of(e.totals),
      history: e.results.map((r) => Map<String, int>.of(r.points)).toList(),
      message: _endMessage,
    );
  }

  void _publishGame() {
    if (_closed) return;
    game.value = _viewFor(_me.id);
    for (final entry in _sockets.entries) {
      try {
        entry.value
            .add(jsonEncode({'t': 'game', ..._viewFor(entry.key).toJson()}));
      } catch (_) {}
    }
  }

  @override
  Future<void> leave() async {
    if (_closed) return;
    _closed = true;
    _timer?.cancel();
    for (final ws in _sockets.values) {
      try {
        await ws.close();
      } catch (_) {}
    }
    _sockets.clear();
    try {
      await _server?.close(force: true);
    } catch (_) {}
    _udp?.close();
  }
}
