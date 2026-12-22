import '../models/role.dart';
import 'game_config.dart';

class ScoreCalculator {
  /// Returns points for every player in one round.
  ///
  /// [roles]: playerId -> Role
  /// [policeGuessId]: the player the police accused as Kallan
  static Map<String, int> calculate({
    required Map<String, Role> roles,
    required String policeGuessId,
  }) {
    final kallanId =
        roles.entries.firstWhere((e) => e.value == Role.kallan).key;
    final caught = policeGuessId == kallanId;

    final scores = <String, int>{};
    for (final entry in roles.entries) {
      final role = entry.value;
      if (role == Role.police) {
        scores[entry.key] = caught ? GameConfig.policeCatchPoints : 0;
      } else if (role == Role.kallan) {
        scores[entry.key] = caught ? 0 : GameConfig.kallanEscapePoints;
      } else {
        scores[entry.key] = role.points;
      }
    }
    return scores;
  }
}
