import '../models/role.dart';

class GameConfig {
  static const int minPlayers = 3;
  static const int maxPlayers = 10;
  static const List<int> roundOptions = [5, 10, 15];

  /// Points when the police catches the Kallan.
  static const int policeCatchPoints = 500;

  /// Points the Kallan gets when he escapes.
  static const int kallanEscapePoints = 500;

  /// Roles added one by one as the number of players grows.
  /// 3 players use the first 3, 4 players use the first 4, and so on.
  static const List<Role> roleOrder = [
    Role.police,
    Role.kallan,
    Role.raja,
    Role.manthri,
    Role.rani,
    Role.pattalam,
    Role.judge,
    Role.doctor,
    Role.praja,
    Role.praja,
  ];

  /// The roles used for a game with [playerCount] players.
  static List<Role> rolesFor(int playerCount) {
    if (playerCount < minPlayers || playerCount > maxPlayers) {
      throw ArgumentError(
          'Players must be between $minPlayers and $maxPlayers, got $playerCount');
    }
    return roleOrder.sublist(0, playerCount);
  }
}
