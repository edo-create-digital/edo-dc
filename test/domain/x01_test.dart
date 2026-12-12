import 'package:edo_dc/domain/dart_hit.dart';
import 'package:edo_dc/domain/engine.dart';
import 'package:edo_dc/domain/x01.dart';
import 'package:flutter_test/flutter_test.dart';

const t20 = DartHit(20, 3);
const d20 = DartHit(20, 2);
const s20 = DartHit(20, 1);

X01Engine game({
  int players = 1,
  int start = 501,
  bool doubleOut = true,
  int legs = 1,
  int sets = 1,
}) => X01Engine(
  players: players,
  startScore: start,
  doubleOut: doubleOut,
  legsToWin: legs,
  setsToWin: sets,
);

void throwAll(GameEngine e, List<DartHit> hits) {
  for (final h in hits) {
    e.apply(h);
  }
}

void main() {
  test('three darts are one turn, then the next player throws', () {
    final e = game(players: 2);
    throwAll(e, [t20, t20, t20]);
    expect(e.remaining, [321, 501]);
    expect(e.current, 1);
    expect(e.turn, isEmpty);
    expect(e.lastTurns[0], [t20, t20, t20]);
    expect(e.playerStats[0].ton80, 1);
    expect(e.playerStats[0].highestVisit, 180);
  });

  test('below zero, leaving 1 and zero without a double are busts', () {
    var e = game(start: 40);
    e.apply(t20);
    expect(e.remaining[0], 40);
    expect(e.event, GameEvent.bust);
    expect(e.lastBust[0], isTrue);

    e = game(start: 41);
    e.apply(d20);
    expect(e.remaining[0], 41);
    expect(e.event, GameEvent.bust);

    e = game(start: 20);
    e.apply(s20);
    expect(e.remaining[0], 20);
    expect(e.event, GameEvent.bust);
    expect(e.finished, isFalse);
  });

  test('a bust takes back the whole turn, the darts still count', () {
    final e = game(start: 100);
    throwAll(e, [s20, s20, t20]);
    expect(e.remaining[0], 100);
    expect(e.playerStats[0].points, 0);
    expect(e.playerStats[0].darts, 3);
    expect(e.playerStats[0].visits, 1);
  });

  test('a double on zero wins', () {
    final e = game(start: 40);
    e.apply(d20);
    expect(e.finished, isTrue);
    expect(e.winner, 0);
    expect(e.event, GameEvent.matchWon);
    final s = e.playerStats[0];
    expect(s.highestCheckout, 40);
    expect(s.bestLeg, 1);
    expect(s.dartsAtDouble, 1);
    expect(s.checkouts, 1);
  });

  test('the bullseye counts as a double', () {
    final e = game(start: 50);
    e.apply(DartHit.bull);
    expect(e.finished, isTrue);
  });

  test('straight out ends on any field', () {
    final e = game(start: 20, doubleOut: false);
    e.apply(s20);
    expect(e.finished, isTrue);
  });

  test('the average is points per three darts', () {
    final e = game();
    throwAll(e, [t20, s20, DartHit.miss]);
    expect(e.playerStats[0].average, 80);
    expect(e.remaining[0], 421);
  });

  test('legs: the other player starts the next leg, the match needs all its legs', () {
    final e = game(players: 2, start: 40, legs: 2);
    e.apply(d20);
    expect(e.event, GameEvent.legWon);
    expect(e.legs, [1, 0]);
    expect(e.remaining, [40, 40]);
    expect(e.current, 1);
    expect(e.finished, isFalse);
    e.apply(d20);
    expect(e.legs, [1, 1]);
    expect(e.current, 0);
    e.apply(d20);
    expect(e.finished, isTrue);
    expect(e.winner, 0);
  });

  test('sets: legs start again at zero after a set', () {
    final e = game(players: 2, start: 40, sets: 2);
    e.apply(d20);
    expect(e.event, GameEvent.setWon);
    expect(e.sets, [1, 0]);
    expect(e.legs, [0, 0]);
    expect(e.current, 1);
    throwAll(e, [DartHit.miss, DartHit.miss, DartHit.miss]);
    e.apply(d20);
    expect(e.finished, isTrue);
    expect(e.sets, [2, 0]);
  });
}
