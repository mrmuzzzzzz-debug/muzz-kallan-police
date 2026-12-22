import '../core/constants/shirt_colors.dart';

class GamePlayer {
  final String id;
  final String name;
  final int colorIndex;
  final bool isHuman;

  const GamePlayer({
    required this.id,
    required this.name,
    required this.colorIndex,
    required this.isHuman,
  });

  ShirtColor get shirt => ShirtColors.all[colorIndex];
}
