import 'package:flutter_test/flutter_test.dart';
import 'package:kallan_police/game_logic/game_config.dart';
import 'package:kallan_police/game_logic/game_engine.dart';
import 'package:kallan_police/game_logic/role_distributor.dart';
import 'package:kallan_police/game_logic/score_calculator.dart';
import 'package:kallan_police/models/role.dart';

List<String> players(int n) => List.generate(n, (i) => 'p${i + 1}');

void main() {
  test('role count always equals player count (3 to 10)', () {
    for (int n = 3; n <= 10; n++) {
      expect(GameConfig.rolesFor(n).length, n);
    }
  });

  test('every game has exactly one Police and one Kallan', () {
    for (int n = 3; n <= 10; n++) {
      final roles = GameConfig.rolesFor(n);
      expect(roles.where((r) => r == Role.police).length, 1);
      expect(roles.where((r) => r == Role.kallan).length, 1);
    }
  });

  test('10 players have 2 Praja, 9 players have 1', () {
    expect(GameConfig.rolesFor(10).where((r) => r == Role.praja).length, 2);
    expect(GameConfig.rolesFor(9).where((r) => r == Role.praja).length, 1);
    expect(GameConfig.rolesFor(8).where((r) => r == Role.praja).length, 0);
  });

  test('distribution gives every player one role and unique roles stay unique',
      () {
    final map = RoleDistributor().distribute(players(8));
    expect(map.length, 8);
    expect(map.values.toSet().length, 8);
  });

  test('distribution changes between rounds', () {
    final d = RoleDistributor();
    final seen = <String>{};
    for (int i = 0; i < 30; i++) {
      final m = d.distribute(players(6));
      seen.add(m.entries.map((e) => '${e.key}${e.value.name}').join());
    }
    expect(seen.length > 1, true);
  });

  test('police catches Kallan: police 500, Kallan 0', () {
    final roles = {
      'a': Role.police,
      'b': Role.kallan,
      'c': Role.raja,
    };
    final s = ScoreCalculator.calculate(roles: roles, policeGuessId: 'b');
    expect(s['a'], 500);
    expect(s['b'], 0);
    expect(s['c'], 1000);
  });

  test('police guesses wrong: police 0, Kallan 500, others normal', () {
    final roles = {
      'a': Role.police,
      'b': Role.kallan,
      'c': Role.raja,
    };
    final s = ScoreCalculator.calculate(roles: roles, policeGuessId: 'c');
    expect(s['a'], 0);
    expect(s['b'], 500);
    expect(s['c'], 1000);
  });

  test('all role points are correct', () {
    expect(Role.raja.points, 1000);
    expect(Role.manthri.points, 900);
    expect(Role.rani.points, 800);
    expect(Role.pattalam.points, 600);
    expect(Role.judge.points, 500);
    expect(Role.doctor.points, 400);
    expect(Role.praja.points, 100);
  });

  test('police cannot guess himself and only police can guess', () {
    final e = GameEngine(playerIds: players(5), totalRounds: 5);
    e.startRound();
    final police = e.policeId;
    final other = players(5).firstWhere((p) => p != police);
    expect(() => e.submitGuess(byPlayerId: police, guessId: police),
        throwsArgumentError);
    expect(() => e.submitGuess(byPlayerId: other, guessId: police),
        throwsStateError);
  });

  test('full game: totals add up and game finishes after chosen rounds', () {
    final ids = players(5);
    final e = GameEngine(playerIds: ids, totalRounds: 5);
    for (int r = 0; r < 5; r++) {
      e.startRound();
      final police = e.policeId;
      final guess = ids.firstWhere((p) => p != police);
      e.submitGuess(byPlayerId: police, guessId: guess);
    }
    expect(e.isFinished, true);
    expect(e.results.length, 5);

    for (final id in ids) {
      final sum = e.results.fold<int>(0, (s, r) => s + r.points[id]!);
      expect(e.totals[id], sum);
    }
    expect(() => e.startRound(), throwsStateError);
  });

  test('tied scores share the same rank', () {
    final ids = players(3);
    final e = GameEngine(playerIds: ids, totalRounds: 5);
    final ranks = e.ranking();
    expect(ranks.every((r) => r.rank == 1), true);
  });

  test('duplicate players and wrong player counts are rejected', () {
    expect(() => GameEngine(playerIds: ['a', 'a', 'b'], totalRounds: 5),
        throwsArgumentError);
    expect(() => GameEngine(playerIds: players(2), totalRounds: 5),
        throwsArgumentError);
    expect(() => GameEngine(playerIds: players(11), totalRounds: 5),
        throwsArgumentError);
    expect(() => GameEngine(playerIds: players(4), totalRounds: 7),
        throwsArgumentError);
  });
}
