import 'dart:math';
import '../models/role.dart';
import 'game_config.dart';

class RoleDistributor {
  final Random _random;

  RoleDistributor([Random? random]) : _random = random ?? Random.secure();

  /// Shuffles the roles and returns a map: playerId -> Role.
  /// The number of roles always equals the number of players.
  Map<String, Role> distribute(List<String> playerIds) {
    final roles = List<Role>.from(GameConfig.rolesFor(playerIds.length));
    roles.shuffle(_random);
    return {
      for (int i = 0; i < playerIds.length; i++) playerIds[i]: roles[i],
    };
  }
}
