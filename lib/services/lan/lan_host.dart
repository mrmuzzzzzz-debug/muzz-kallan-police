import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../../core/constants/shirt_colors.dart';
import '../../game_logic/game_config.dart';
import 'lan_network.dart';
import 'lan_protocol.dart';

/// The host phone: it keeps the room and all the rules.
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

  @override
  late final ValueNotifier<LobbyState> lobby;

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

  @override
  Future<void> startGame() async {
    // The game can start when at least 3 players are in the room.
    // After the start nobody else can join.
    if (_started || _players.length < GameConfig.minPlayers) return;
    _started = true;
    _publish();
  }

  @override
  Future<void> leave() async {
    if (_closed) return;
    _closed = true;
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
