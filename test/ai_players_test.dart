import 'package:flutter_test/flutter_test.dart';
import 'package:kallan_police/services/offline/ai_players.dart';

void main() {
  test('AI players have unique names and colours, different from human', () {
    for (int n = 2; n <= 9; n++) {
      final ai = AiPlayers.create(
        count: n,
        humanName: 'Arun',
        humanColorIndex: 1,
      );
      expect(ai.length, n);
      expect(ai.map((p) => p.name).toSet().length, n);
      expect(ai.map((p) => p.colorIndex).toSet().length, n);
      expect(ai.any((p) => p.colorIndex == 1), false);
      expect(ai.any((p) => p.isHuman), false);
    }
  });
}
