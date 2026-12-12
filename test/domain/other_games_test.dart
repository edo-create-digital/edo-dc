import 'package:edo_dc/domain/clock.dart';
import 'package:edo_dc/domain/cricket.dart';
import 'package:edo_dc/domain/dart_hit.dart';
import 'package:edo_dc/domain/engine.dart';
import 'package:edo_dc/domain/killer.dart';
import 'package:flutter_test/flutter_test.dart';

const miss = DartHit.miss;
const t20 = DartHit(20, 3);

void throwAll(GameEngine e, List<DartHit> hits) {
  for (final h in hits) {
    e.apply(h);
  }
}

void main() {
  group('Around the Clock', () {
    test('numbers in order, every ring counts', () {
      final e = ClockEngine(players: 1);
      e.apply(const DartHit(1, 3));
      expect(e.targets[0], 2);
      e.apply(const DartHit(5, 1));
      expect(e.targets[0], 2);
      e.apply(const DartHit(2, 2));
      expect(e.targets[0], 3);
      expect(e.turn, isEmpty);
      expect(e.hits[0], 2);
    });

    test('the bull ends the game', () {
      final e = ClockEngine(players: 2);
      var n = 1;
      while (!e.finished) {
        if (e.current == 0) {
          e.apply(n <= 20 ? DartHit(n, 1) : DartHit.outerBull);
          n++;
        } else {
          e.apply(miss);
        }
      }
      expect(e.winner, 0);
      expect(e.hits[0], 21);
      expect(e.darts[0], 21);
    });
  });

  group('Cricket', () {
    test('three marks close a number, more score while an opponent has it open', () {
      final e = CricketEngine(players: 2);
      e.apply(t20);
      expect(e.marks[0][0], 3);
      expect(e.event, GameEvent.numberClosed);
      e.apply(const DartHit(20, 1));
      expect(e.points[0], 20);
      e.apply(const DartHit(20, 2));
      expect(e.points[0], 60);
      expect(e.current, 1);
    });

    test('no points once everyone has closed the number', () {
      final e = CricketEngine(players: 2);
      throwAll(e, [t20, miss, miss]);
      throwAll(e, [t20, miss, miss]);
      e.apply(t20);
      expect(e.points, [0, 0]);
      expect(e.closedByAll(0), isTrue);
    });

    test('outer bull is one mark, the bullseye two', () {
      final e = CricketEngine(players: 1);
      e.apply(DartHit.outerBull);
      e.apply(DartHit.bull);
      expect(e.marks[0][6], 3);
    });

    test('the winner has everything closed and is not behind on points', () {
      final e = CricketEngine(players: 2);
      const order = [20, 19, 18, 17, 16, 15];
      var i = 0;
      while (!e.finished) {
        if (e.current == 0) {
          e.apply(i < order.length ? DartHit(order[i], 3) : DartHit.bull);
          i++;
        } else {
          e.apply(miss);
        }
      }
      expect(e.winner, 0);
      expect(e.allClosed(0), isTrue);
    });

    test('closing everything is not enough while behind on points', () {
      final e = CricketEngine(players: 2);
      // Player 0 closes the 20 and scores 60 on it.
      throwAll(e, [t20, t20, miss]);
      expect(e.points[0], 60);
      // Player 1 closes everything but has no points.
      throwAll(e, [t20, const DartHit(19, 3), const DartHit(18, 3)]);
      throwAll(e, [miss, miss, miss]);
      throwAll(e, [const DartHit(17, 3), const DartHit(16, 3), const DartHit(15, 3)]);
      throwAll(e, [miss, miss, miss]);
      throwAll(e, [DartHit.bull, DartHit.bull]);
      expect(e.allClosed(1), isTrue);
      expect(e.finished, isFalse);
    });
  });

  group('Killer', () {
    test('numbers first: a miss or a taken number means throwing again', () {
      final e = KillerEngine(players: 2);
      expect(e.assigning, isTrue);
      e.apply(miss);
      expect(e.current, 0);
      e.apply(const DartHit(7, 1));
      expect(e.numbers[0], 7);
      expect(e.event, GameEvent.numberAssigned);
      expect(e.current, 1);
      e.apply(const DartHit(7, 3));
      expect(e.current, 1);
      e.apply(const DartHit(12, 2));
      expect(e.numbers[1], 12);
      expect(e.assigning, isFalse);
      expect(e.current, 0);
    });

    test('the own double makes a killer, a killer takes lives, the last one wins', () {
      final e = KillerEngine(players: 2, startLives: 2);
      throwAll(e, [const DartHit(7, 1), const DartHit(12, 1)]);
      e.apply(const DartHit(12, 2));
      expect(e.lives[1], 2, reason: 'not a killer yet');
      e.apply(const DartHit(7, 2));
      expect(e.killer[0], isTrue);
      expect(e.event, GameEvent.becameKiller);
      e.apply(const DartHit(12, 2));
      expect(e.lives[1], 1);
      expect(e.current, 1);
      throwAll(e, [miss, miss, miss]);
      e.apply(const DartHit(12, 2));
      expect(e.finished, isTrue);
      expect(e.winner, 0);
    });

    test('a killer who hits the own double again loses a life', () {
      final e = KillerEngine(players: 2, startLives: 1);
      throwAll(e, [const DartHit(7, 1), const DartHit(12, 1)]);
      e.apply(const DartHit(7, 2));
      e.apply(const DartHit(7, 2));
      expect(e.finished, isTrue);
      expect(e.winner, 1);
    });
  });
}
