import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../../core/constants/shirt_colors.dart';
import '../../game_logic/game_config.dart';

class LanProtocol {
  /// Port used by the host phone for the game connection.
  static const int wsPort = 45455;

  /// Port used to find rooms on the network.
  static const int discoveryPort = 45454;

  static const String findPrefix = 'KP_FIND:';
  static const String herePrefix = 'KP_HERE:';

  static final RegExp roomPattern = RegExp(r'^KP\d{4}$');

  static String newRoomId() => 'KP${1000 + Random().nextInt(9000)}';

  static String newPlayerId() {
    final r = Random.secure();
    return List.generate(12, (_) => r.nextInt(16).toRadixString(16)).join();
  }

  /// Turns received text into a map, or null if it is not valid.
  static Map<String, dynamic>? decode(dynamic data) {
    if (data is! String) return null;
    try {
      final v = jsonDecode(data);
      if (v is Map) return Map<String, dynamic>.from(v);
    } catch (_) {}
    return null;
  }
}

class LanPlayer {
  final String id;
  final String name;
  final int colorIndex;

  const LanPlayer({
    required this.id,
    required this.name,
    required this.colorIndex,
  });

  ShirtColor get shirt => ShirtColors.all[colorIndex];

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'color': colorIndex};

  factory LanPlayer.fromJson(Map<String, dynamic> j) => LanPlayer(
        id: j['id'] as String,
        name: j['name'] as String,
        colorIndex: j['color'] as int,
      );
}

/// Everything the waiting room needs to show.
class LobbyState {
  final String roomId;
  final int maxPlayers;
  final int rounds;
  final List<LanPlayer> players;
  final String myId;
  final String hostId;
  final String hostAddress;
  final bool started;
  final bool lost;
  final String? message;

  const LobbyState({
    required this.roomId,
    required this.maxPlayers,
    required this.rounds,
    required this.players,
    required this.myId,
    required this.hostId,
    required this.hostAddress,
    this.started = false,
    this.lost = false,
    this.message,
  });

  /// Every slot of the room is taken.
  bool get isFull => maxPlayers > 0 && players.length == maxPlayers;

  /// Enough players are here to start (at least 3).
  bool get canStart => players.length >= GameConfig.minPlayers;

  bool get iAmHost => myId == hostId;

  LobbyState copyWith({bool? lost, String? message}) => LobbyState(
        roomId: roomId,
        maxPlayers: maxPlayers,
        rounds: rounds,
        players: players,
        myId: myId,
        hostId: hostId,
        hostAddress: hostAddress,
        started: started,
        lost: lost ?? this.lost,
        message: message ?? this.message,
      );
}

/// Common shape of the host side and the client side.
abstract class LanConnection {
  ValueNotifier<LobbyState> get lobby;
  bool get isHost;
  Future<void> startGame();
  Future<void> leave();
}
