import 'dart:math' as math;

import 'package:edo_dc/domain/bot.dart';
import 'package:edo_dc/domain/clock.dart';
import 'package:edo_dc/domain/cricket.dart';
import 'package:edo_dc/domain/dart_hit.dart';
import 'package:edo_dc/domain/game_config.dart';
import 'package:edo_dc/domain/killer.dart';
import 'package:edo_dc/domain/match.dart';
import 'package:edo_dc/domain/x01.dart';
import 'package:flutter_test/flutter_test.dart';

const t20 = DartHit(20, 3);
const s20 = DartHit(20, 1);

const twoPeople = [PlayerSetup(name: 'Anna'), PlayerSetup(name: 'Ben')];
const personAndBot = [PlayerSetup(name: 'Anna'), PlayerSetup(name: 'Bot Kneipe', bot: 'b2')];

void main() {
  group('undo', () {
    test('goes back across the end of a turn', () {
      final m = Match(const GameConfig(mode: GameMode.x01, players: twoPeople));
      for (final h in [t20, t20, t20, s20]) {
        m.throwDart(h);
      }
      m.undo();
      var e = m.engine as X01Engine;
      expect(e.remaining, [321, 501]);
      expect(e.current, 1);
      m.undo();
      e = m.engine as X01Engine;
      expect(e.remaining[0], 381);
      expect(e.current, 0);
      expect(e.turn.length, 2);
      expect(m.dartCount, 2);
    });

    test('takes the darts a bot threw after the last dart of a person with it', () {
      final m = Match(const GameConfig(mode: GameMode.x01, players: personAndBot));
      for (final h in [t20, t20, t20, s20, s20]) {
        m.throwDart(h);
      }
      m.undo();
      final e = m.engine as X01Engine;
      expect(e.current, 0);
      expect(e.turn.length, 2);
      expect(e.remaining, [381, 501]);
      expect(m.dartCount, 2);
    });

    test('nothing counts after the end of the game', () {
      final m = Match(
        const GameConfig(mode: GameMode.x01, players: twoPeople, startScore: 40),
      );
      m.throwDart(const DartHit(20, 2));
      m.throwDart(t20);
      expect(m.engine.finished, isTrue);
      expect(m.dartCount, 1);
      m.undo();
      expect(m.engine.finished, isFalse);
      expect(m.canUndo, isFalse);
    });
  });

  group('bots', () {
    test('aim at the finish when there is one, otherwise score or set up a double', () {
      expect(x01Target(501, 3), t20);
      expect(x01Target(170, 3), t20);
      expect(x01Target(40, 1), const DartHit(20, 2));
      expect(x01Target(50, 1), DartHit.bull);
      expect(x01Target(45, 1), const DartHit(13, 1));
      expect(x01Target(100, 1), t20);
    });

    test('a strong bot finishes 501 in a sensible number of darts', () {
      final bot = Bot(botLevelOf('b5'), math.Random(7));
      final e = X01Engine(players: 1);
      var darts = 0;
      while (!e.finished && darts < 400) {
        e.apply(bot.throwAt(bot.target(e)).hit);
        darts++;
      }
      expect(e.finished, isTrue);
      expect(darts, lessThan(150));
    });

    test('aim at what the other games need', () {
      final bot = Bot(botLevelOf('b3'), math.Random(1));
      expect(bot.target(ClockEngine(players: 1)), const DartHit(1, 1));
      expect(bot.target(CricketEngine(players: 2)), t20);
      final killer = KillerEngine(players: 2);
      expect(bot.target(killer).multiplier, 1, reason: 'throwing for a number: any single');
      killer.apply(const DartHit(7, 1));
      killer.apply(const DartHit(12, 1));
      expect(bot.target(killer), const DartHit(7, 2));
      killer.apply(const DartHit(7, 2));
      expect(bot.target(killer), const DartHit(12, 2));
    });

    test('every game can be played to the end by bots', () {
      for (final mode in GameMode.values) {
        final config = GameConfig(
          mode: mode,
          players: const [
            PlayerSetup(name: 'Bot 1', bot: 'b5'),
            PlayerSetup(name: 'Bot 2', bot: 'b4'),
          ],
          startScore: 301,
        );
        final m = Match(config);
        final random = math.Random(3);
        final bots = [Bot(botLevelOf('b5'), random), Bot(botLevelOf('b4'), random)];
        while (!m.engine.finished && m.dartCount < 5000) {
          final bot = bots[m.engine.current];
          m.throwDart(bot.throwAt(bot.target(m.engine)).hit);
        }
        expect(m.engine.finished, isTrue, reason: '$mode');
        expect(m.engine.winner, isNotNull);
        expect(m.engine.stats().length, 2);
      }
    });
  });
}
