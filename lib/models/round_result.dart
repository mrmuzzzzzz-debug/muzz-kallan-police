import 'role.dart';

class RoundResult {
  final int roundNumber;
  final Map<String, Role> roles;
  final String policeId;
  final String kallanId;
  final String policeGuessId;
  final bool caught;
  final Map<String, int> points;

  const RoundResult({
    required this.roundNumber,
    required this.roles,
    required this.policeId,
    required this.kallanId,
    required this.policeGuessId,
    required this.caught,
    required this.points,
  });
}
