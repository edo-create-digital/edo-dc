import 'dart:math' as math;

import 'board.dart';
import 'checkout.dart';
import 'clock.dart';
import 'cricket.dart';
import 'dart_hit.dart';
import 'engine.dart';
import 'killer.dart';
import 'x01.dart';

/// How well a bot throws.
class BotLevel {
  const BotLevel(this.id, this.name, this.sigma, this.average);

  final String id;
  final String name;

  /// Scatter of the darts around the aiming point, as a share of the board radius.
  final double sigma;

  /// The three-dart average this scatter gives on 501 double out (simulated over
  /// several hundred legs).
  final int average;
}

const botLevels = [
  BotLevel('b1', 'Einsteiger', 0.21, 25),
  BotLevel('b2', 'Kneipe', 0.14, 36),
  BotLevel('b3', 'Verein', 0.1, 49),
  BotLevel('b4', 'Liga', 0.075, 64),
  BotLevel('b5', 'Profi', 0.045, 91),
];

BotLevel botLevelOf(String? id) =>
    botLevels.firstWhere((b) => b.id == id, orElse: () => botLevels.first);

/// Scores a bot likes to leave: the doubles that are easy to finish on.
const _leaves = [32, 40, 16, 24, 36, 20, 8, 12, 4, 28, 2];

/// Where to aim in X01 with [remaining] points and [darts] darts in hand.
DartHit x01Target(int remaining, int darts, {bool doubleOut = true}) {
  final route = checkout(remaining, darts, doubleOut: doubleOut);
  if (route != null) return route.first;
  // No finish with these darts: score as long as treble 20 cannot bust.
  if (remaining - 60 >= (doubleOut ? 2 : 1)) return const DartHit(20, 3);
  // Otherwise leave a good double.
  for (final leave in _leaves) {
    final d = remaining - leave;
    if (d >= 1 && d <= 20) return DartHit(d, 1);
    if (d == 25) return DartHit.outerBull;
  }
  return const DartHit(1, 1);
}

/// A computer opponent: picks a field like a player would and misses it like one.
class Bot {
  Bot(this.level, [math.Random? random]) : _random = random ?? math.Random();

  final BotLevel level;
  final math.Random _random;

  /// The field the bot aims at in the current state of [engine].
  DartHit target(GameEngine engine) {
    final p = engine.current;
    if (engine is X01Engine) {
      return x01Target(engine.remaining[p], engine.dartsLeft, doubleOut: engine.doubleOut);
    }
    if (engine is ClockEngine) {
      final t = engine.targets[p];
      return t >= ClockEngine.bullTarget ? DartHit.bull : DartHit(t, 1);
    }
    if (engine is CricketEngine) return _cricketTarget(engine, p);
    if (engine is KillerEngine) return _killerTarget(engine, p);
    return const DartHit(20, 3);
  }

  DartHit _cricketTarget(CricketEngine engine, int p) {
    DartHit aim(int n) => n == 25 ? DartHit.bull : DartHit(n, 3);
    // Close from the top down.
    for (var i = 0; i < CricketEngine.numbers.length; i++) {
      if (engine.marks[p][i] < 3) return aim(CricketEngine.numbers[i]);
    }
    // Everything closed but behind on points: score where someone is still open.
    for (var i = 0; i < CricketEngine.numbers.length; i++) {
      if (!engine.closedByAll(i)) return aim(CricketEngine.numbers[i]);
    }
    return DartHit.bull;
  }

  DartHit _killerTarget(KillerEngine engine, int p) {
    if (engine.assigning) {
      final free = [
        for (var n = 1; n <= 20; n++)
          if (!engine.numbers.contains(n)) n,
      ];
      return DartHit(free[_random.nextInt(free.length)], 1);
    }
    if (!engine.killer[p]) return DartHit(engine.numbers[p], 2);
    // As a killer: go for the player with the most lives.
    var victim = -1;
    for (var o = 0; o < engine.playerCount; o++) {
      if (o == p || engine.lives[o] <= 0) continue;
      if (victim < 0 || engine.lives[o] > engine.lives[victim]) victim = o;
    }
    return victim < 0 ? DartHit.bull : DartHit(engine.numbers[victim], 2);
  }

  /// Throws at [target] on a real board: where the dart lands and what it scores.
  ({DartHit hit, double dx, double dy}) throwAt(DartHit target) {
    final aim = BoardLayout.real.centerOf(target);
    final dx = aim.dx + _gauss() * level.sigma;
    final dy = aim.dy + _gauss() * level.sigma;
    return (hit: BoardLayout.real.hitAt(dx, dy), dx: dx, dy: dy);
  }

  /// Standard normal number (Box–Muller).
  double _gauss() {
    final u = 1 - _random.nextDouble();
    final v = _random.nextDouble();
    return math.sqrt(-2 * math.log(u)) * math.cos(2 * math.pi * v);
  }
}
