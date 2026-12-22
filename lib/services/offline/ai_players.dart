import 'dart:math';
import '../../core/constants/shirt_colors.dart';
import '../../models/game_player.dart';

class AiPlayers {
  static const List<String> _names = [
    'Anu', 'Biju', 'Chandu', 'Deepa', 'Eby', 'Febin', 'Gopi', 'Hari',
    'Indu', 'Jose', 'Kiran', 'Latha', 'Manu', 'Nimmi', 'Ouseph', 'Priya',
  ];

  /// Makes [count] AI players with random unique names and unique colours.
  static List<GamePlayer> create({
    required int count,
    required String humanName,
    required int humanColorIndex,
    Random? random,
  }) {
    final rnd = random ?? Random();
    final names = _names
        .where((n) => n.toLowerCase() != humanName.trim().toLowerCase())
        .toList()
      ..shuffle(rnd);
    final colors = List<int>.generate(ShirtColors.all.length, (i) => i)
      ..remove(humanColorIndex)
      ..shuffle(rnd);

    return [
      for (int i = 0; i < count; i++)
        GamePlayer(
          id: 'ai${i + 1}',
          name: names[i],
          colorIndex: colors[i],
          isHuman: false,
        ),
    ];
  }

  /// AI police picks a suspect at random (police does not know who is Kallan).
  static String chooseGuess(List<String> candidates, Random rnd) {
    return candidates[rnd.nextInt(candidates.length)];
  }
}
