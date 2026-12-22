import '../models/role.dart';
import '../models/round_result.dart';
import 'game_config.dart';
import 'role_distributor.dart';
import 'score_calculator.dart';

class RankedPlayer {
  final String playerId;
  final int total;
  final int rank;
  const RankedPlayer(this.playerId, this.total, this.rank);
}

class GameEngine {
  final List<String> playerIds;
  final int totalRounds;
  final RoleDistributor _distributor;

  int _currentRound = 0;
  Map<String, Role>? _currentRoles;
  final List<RoundResult> _results = [];
  final Map<String, int> _totals = {};

  GameEngine({
    required this.playerIds,
    required this.totalRounds,
    RoleDistributor? distributor,
  }) : _distributor = distributor ?? RoleDistributor() {
    if (playerIds.length < GameConfig.minPlayers ||
        playerIds.length > GameConfig.maxPlayers) {
      throw ArgumentError('Players must be 3 to 10');
    }
    if (playerIds.toSet().length != playerIds.length) {
      throw ArgumentError('Duplicate players are not allowed');
    }
    if (!GameConfig.roundOptions.contains(totalRounds)) {
      throw ArgumentError('Rounds must be 5, 10 or 15');
    }
    for (final id in playerIds) {
      _totals[id] = 0;
    }
  }

  int get currentRound => _currentRound;
  bool get isFinished => _results.length >= totalRounds;
  List<RoundResult> get results => List.unmodifiable(_results);
  Map<String, int> get totals => Map.unmodifiable(_totals);

  /// Starts the next round and gives new random roles.
  void startRound() {
    if (isFinished) throw StateError('Game is already finished');
    if (_currentRoles != null) {
      throw StateError('Finish the current round first');
    }
    _currentRound++;
    _currentRoles = _distributor.distribute(playerIds);
  }

  /// The secret role of ONE player. Only show this to that player.
  Role roleOf(String playerId) {
    final roles = _currentRoles;
    if (roles == null) throw StateError('Round not started');
    return roles[playerId]!;
  }

  /// The police player of this round (this one is public after the reveal).
  String get policeId {
    final roles = _currentRoles;
    if (roles == null) throw StateError('Round not started');
    return roles.entries.firstWhere((e) => e.value == Role.police).key;
  }

  /// Police accuses [guessId]. Returns the round result.
  RoundResult submitGuess({
    required String byPlayerId,
    required String guessId,
  }) {
    final roles = _currentRoles;
    if (roles == null) throw StateError('Round not started');
    if (byPlayerId != policeId) {
      throw StateError('Only the police can guess');
    }
    if (guessId == policeId) {
      throw ArgumentError('Police cannot select himself');
    }
    if (!playerIds.contains(guessId)) {
      throw ArgumentError('Unknown player');
    }

    final points = ScoreCalculator.calculate(
      roles: roles,
      policeGuessId: guessId,
    );
    final kallanId =
        roles.entries.firstWhere((e) => e.value == Role.kallan).key;

    final result = RoundResult(
      roundNumber: _currentRound,
      roles: Map.unmodifiable(roles),
      policeId: policeId,
      kallanId: kallanId,
      policeGuessId: guessId,
      caught: guessId == kallanId,
      points: Map.unmodifiable(points),
    );

    _results.add(result);
    points.forEach((id, p) => _totals[id] = (_totals[id] ?? 0) + p);
    _currentRoles = null;
    return result;
  }

  /// Final ranking. Players with the same total share the same rank
  /// (for example 1, 2, 2, 4).
  List<RankedPlayer> ranking() {
    final sorted = playerIds.toList()
      ..sort((a, b) => _totals[b]!.compareTo(_totals[a]!));
    final ranked = <RankedPlayer>[];
    for (int i = 0; i < sorted.length; i++) {
      final id = sorted[i];
      final total = _totals[id]!;
      final rank = (i > 0 && ranked[i - 1].total == total)
          ? ranked[i - 1].rank
          : i + 1;
      ranked.add(RankedPlayer(id, total, rank));
    }
    return ranked;
  }
}
