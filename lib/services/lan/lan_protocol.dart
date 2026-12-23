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

// ---------------------------------------------------------------------
// Game state that is sent to every phone
// ---------------------------------------------------------------------

enum LanPhase {
  roundIntro,
  pickCard,
  roleReveal,
  policeReveal,
  guess,
  result,
  roundScore,
  finalBoard,
  ended,
}

Map<String, int> _intMap(dynamic v) {
  final out = <String, int>{};
  if (v is Map) {
    v.forEach((k, val) {
      if (val is num) out[k.toString()] = val.toInt();
    });
  }
  return out;
}

Map<String, String> _stringMap(dynamic v) {
  final out = <String, String>{};
  if (v is Map) {
    v.forEach((k, val) {
      out[k.toString()] = val.toString();
    });
  }
  return out;
}

/// "Player [by] took card number [card]".
class PickInfo {
  final int card;
  final String by;
  const PickInfo({required this.card, required this.by});

  Map<String, dynamic> toJson() => {'card': card, 'by': by};

  factory PickInfo.fromJson(Map<String, dynamic> j) =>
      PickInfo(card: j['card'] as int, by: j['by'] as String);
}

/// The result of one round (roles are public only after the guess).
class RoundSummary {
  final int roundNumber;
  final Map<String, String> roles; // playerId -> Role name
  final String policeId;
  final String kallanId;
  final String guessId;
  final bool caught;
  final Map<String, int> points;

  const RoundSummary({
    required this.roundNumber,
    required this.roles,
    required this.policeId,
    required this.kallanId,
    required this.guessId,
    required this.caught,
    required this.points,
  });

  Map<String, dynamic> toJson() => {
        'n': roundNumber,
        'roles': roles,
        'police': policeId,
        'kallan': kallanId,
        'guess': guessId,
        'caught': caught,
        'points': points,
      };

  factory RoundSummary.fromJson(Map<String, dynamic> j) => RoundSummary(
        roundNumber: (j['n'] as int?) ?? 0,
        roles: _stringMap(j['roles']),
        policeId: (j['police'] as String?) ?? '',
        kallanId: (j['kallan'] as String?) ?? '',
        guessId: (j['guess'] as String?) ?? '',
        caught: j['caught'] == true,
        points: _intMap(j['points']),
      );
}

class RankEntry {
  final String id;
  final int total;
  final int rank;
  const RankEntry(this.id, this.total, this.rank);
}

/// What one phone needs to draw the game screen.
class GameView {
  final LanPhase phase;
  final int round;
  final int totalRounds;
  final List<LanPlayer> players;
  final List<PickInfo> picks;

  /// The secret role of THIS phone only (Role name).
  final String? myRole;
  final String? policeId;
  final RoundSummary? summary;
  final Map<String, int> totals;
  final List<Map<String, int>> history;
  final String? message;

  const GameView({
    this.phase = LanPhase.roundIntro,
    this.round = 0,
    this.totalRounds = 0,
    this.players = const [],
    this.picks = const [],
    this.myRole,
    this.policeId,
    this.summary,
    this.totals = const {},
    this.history = const [],
    this.message,
  });

  bool get isEmpty => players.isEmpty;

  /// Ranking by total points. Same total = same rank.
  List<RankEntry> get ranking {
    final ids = players.map((p) => p.id).toList()
      ..sort((a, b) => (totals[b] ?? 0).compareTo(totals[a] ?? 0));
    final out = <RankEntry>[];
    for (int i = 0; i < ids.length; i++) {
      final t = totals[ids[i]] ?? 0;
      final rank = (i > 0 && out[i - 1].total == t) ? out[i - 1].rank : i + 1;
      out.add(RankEntry(ids[i], t, rank));
    }
    return out;
  }

  Map<String, dynamic> toJson() => {
        'phase': phase.name,
        'round': round,
        'total': totalRounds,
        'players': players.map((p) => p.toJson()).toList(),
        'picks': picks.map((p) => p.toJson()).toList(),
        'myRole': myRole,
        'police': policeId,
        'summary': summary?.toJson(),
        'totals': totals,
        'history': history,
        'message': message,
      };

  factory GameView.fromJson(Map<String, dynamic> j) {
    var phase = LanPhase.roundIntro;
    try {
      phase = LanPhase.values.byName(j['phase'] as String);
    } catch (_) {}

    final players = <LanPlayer>[];
    final rawPlayers = j['players'];
    if (rawPlayers is List) {
      for (final e in rawPlayers) {
        if (e is Map) {
          players.add(LanPlayer.fromJson(Map<String, dynamic>.from(e)));
        }
      }
    }

    final picks = <PickInfo>[];
    final rawPicks = j['picks'];
    if (rawPicks is List) {
      for (final e in rawPicks) {
        if (e is Map) {
          picks.add(PickInfo.fromJson(Map<String, dynamic>.from(e)));
        }
      }
    }

    final history = <Map<String, int>>[];
    final rawHistory = j['history'];
    if (rawHistory is List) {
      for (final e in rawHistory) {
        history.add(_intMap(e));
      }
    }

    final s = j['summary'];
    return GameView(
      phase: phase,
      round: (j['round'] as int?) ?? 0,
      totalRounds: (j['total'] as int?) ?? 0,
      players: players,
      picks: picks,
      myRole: j['myRole'] as String?,
      policeId: j['police'] as String?,
      summary:
          s is Map ? RoundSummary.fromJson(Map<String, dynamic>.from(s)) : null,
      totals: _intMap(j['totals']),
      history: history,
      message: j['message'] as String?,
    );
  }
}

/// Common shape of the host side and the client side.
abstract class LanConnection {
  ValueNotifier<LobbyState> get lobby;
  ValueNotifier<GameView> get game;
  bool get isHost;

  /// Host only: start the game from the waiting room.
  Future<void> startGame();

  /// Take a paper card (0 to players-1).
  void pickCard(int card);

  /// Police only: say who the Kallan is.
  void submitGuess(String playerId);

  /// Host only: go on from the scoreboard.
  void nextRound();

  Future<void> leave();
}
