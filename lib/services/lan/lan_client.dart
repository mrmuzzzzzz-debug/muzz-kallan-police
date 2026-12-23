import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'lan_protocol.dart';

/// A phone that joins a room made by another phone.
class LanClient implements LanConnection {
  final String roomId;
  final LanPlayer me;
  final String address;
  final int port;

  WebSocket? _ws;
  Completer<String?>? _joinWait;
  bool _left = false;

  LanClient({
    required this.roomId,
    required this.me,
    required this.address,
    required this.port,
  });

  @override
  late final ValueNotifier<LobbyState> lobby = ValueNotifier(LobbyState(
    roomId: roomId,
    maxPlayers: 0,
    rounds: 0,
    players: const [],
    myId: me.id,
    hostId: '',
    hostAddress: address,
  ));

  @override
  final ValueNotifier<GameView> game = ValueNotifier(const GameView());

  @override
  bool get isHost => false;

  /// Connects and joins the room. Returns null if all is well,
  /// otherwise a message that can be shown to the player.
  Future<String?> join() async {
    try {
      _ws = await WebSocket.connect('ws://$address:$port')
          .timeout(const Duration(seconds: 5));
    } catch (_) {
      return 'Could not connect to the host';
    }
    final ws = _ws!;
    ws.pingInterval = const Duration(seconds: 5);

    final wait = Completer<String?>();
    _joinWait = wait;

    ws.listen(
      (data) {
        final msg = LanProtocol.decode(data);
        if (msg == null) return;
        final t = msg['t'];
        if (t == 'joined') {
          if (!wait.isCompleted) wait.complete(null);
        } else if (t == 'reject') {
          if (!wait.isCompleted) {
            wait.complete((msg['reason'] as String?) ?? 'Could not join');
          }
        } else if (t == 'lobby') {
          _onLobby(msg);
        } else if (t == 'game') {
          game.value = GameView.fromJson(msg);
        }
      },
      onDone: _onClosed,
      onError: (_) => _onClosed(),
    );

    ws.add(jsonEncode({
      't': 'join',
      'room': roomId,
      'id': me.id,
      'name': me.name,
      'color': me.colorIndex,
    }));

    return wait.future.timeout(const Duration(seconds: 6),
        onTimeout: () => 'The host did not answer');
  }

  void _onLobby(Map<String, dynamic> m) {
    final raw = m['players'];
    final players = <LanPlayer>[];
    if (raw is List) {
      for (final e in raw) {
        if (e is Map) {
          players.add(LanPlayer.fromJson(Map<String, dynamic>.from(e)));
        }
      }
    }
    lobby.value = LobbyState(
      roomId: roomId,
      maxPlayers: (m['max'] as int?) ?? 0,
      rounds: (m['rounds'] as int?) ?? 0,
      players: players,
      myId: me.id,
      hostId: (m['host'] as String?) ?? '',
      hostAddress: address,
      started: m['started'] == true,
    );
  }

  void _onClosed() {
    final w = _joinWait;
    if (w != null && !w.isCompleted) w.complete('Connection closed');
    if (!_left) {
      lobby.value = lobby.value
          .copyWith(lost: true, message: 'The host closed the room.');
    }
  }

  void _send(Map<String, dynamic> m) {
    try {
      _ws?.add(jsonEncode(m));
    } catch (_) {}
  }

  @override
  Future<void> startGame() async {
    // Only the host can start the game.
  }

  @override
  void pickCard(int card) => _send({'t': 'pick', 'card': card});

  @override
  void submitGuess(String playerId) => _send({'t': 'guess', 'id': playerId});

  @override
  void nextRound() {
    // Only the host can go to the next round.
  }

  @override
  Future<void> leave() async {
    if (_left) return;
    _left = true;
    try {
      _ws?.add(jsonEncode({'t': 'leave'}));
      await _ws?.close();
    } catch (_) {}
  }
}
