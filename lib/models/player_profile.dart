import '../core/constants/shirt_colors.dart';

class PlayerProfile {
  final String name;
  final int colorIndex;

  const PlayerProfile({required this.name, required this.colorIndex});

  ShirtColor get shirt => ShirtColors.all[colorIndex];
}
