import 'dart:math' as math;

import 'dart_hit.dart';
import 'engine.dart';

/// What one player did in an X01 match.
class X01Stats {
  int darts = 0;
  int points = 0;
  int visits = 0;

  /// Visits of 100–139, 140–179 and 180 points.
  int tons = 0;
  int ton40 = 0;
  int ton80 = 0;

  int highestVisit = 0;
  int highestCheckout = 0;

  /// Darts thrown while one dart could have finished the leg, and legs finished.
  int dartsAtDouble = 0;
  int checkouts = 0;

  int legsWon = 0;

  /// Fewest darts for a won leg.
  int? bestLeg;

  /// Points per three darts.
  double get average => darts == 0 ? 0 : points * 3 / darts;

  Map<String, num> toMap() => {
    'darts': darts,
    'points': points,
    'visits': visits,
    'tons': tons,
    'ton40': ton40,
    'ton80': ton80,
    'highVisit': highestVisit,
    'highCheckout': highestCheckout,
    'dartsAtDouble': dartsAtDouble,
    'checkouts': checkouts,
    'legsWon': legsWon,
    if (bestLeg != null) 'bestLeg': bestLeg!,
  };
}

/// 301, 501, 701: from the start score down to exactly zero.
///
/// With [doubleOut] the last dart must be a double (the bullseye counts). A turn that
/// goes below zero, leaves 1, or reaches zero without a double is a bust: the score goes
/// back to what it was before the turn. A match is won with [setsToWin] sets of
/// [legsToWin] legs each; the player who starts changes with every leg.
class X01Engine extends GameEngine {
  X01Engine({
    required int players,
    this.startScore = 501,
    this.doubleOut = true,
    this.legsToWin = 1,
    this.setsToWin = 1,
  }) : remaining = List.filled(players, startScore),
       legs = List.filled(players, 0),
       sets = List.filled(players, 0),
       playerStats = List.generate(players, (_) => X01Stats()),
       _legDarts = List.filled(players, 0),
       _turnStart = startScore,
       super(players);

  final int startScore;
  final bool doubleOut;
  final int legsToWin;
  final int setsToWin;

  final List<int> remaining;
  final List<int> legs;
  final List<int> sets;
  final List<X01Stats> playerStats;
  final List<int> _legDarts;

  int _turnStart;
  int _turnPoints = 0;
  int _legsPlayed = 0;

  /// Points of the running turn.
  int get turnPoints => _turnPoints;

  /// Whether one dart can finish [score] in double out.
  static bool oneDartFinish(int score) =>
      score == 50 || (score >= 2 && score <= 40 && score.isEven);

  @override
  void apply(DartHit hit) {
    if (finished) return;
    event = null;
    final p = current;
    eventPlayer = p;
    final s = playerStats[p];
    final before = remaining[p];
    if (doubleOut && oneDartFinish(before)) s.dartsAtDouble++;
    s.darts++;
    _legDarts[p]++;
    turn.add(hit);

    final after = before - hit.score;
    final bust = after < 0 || (doubleOut && (after == 1 || (after == 0 && !hit.isDouble)));
    if (bust) {
      // The points of this turn do not count.
      s.points -= _turnPoints;
      remaining[p] = _turnStart;
      _closeVisit(s, 0);
      endTurn(bust: true);
      event = GameEvent.bust;
      _beginTurn();
      return;
    }

    remaining[p] = after;
    s.points += hit.score;
    _turnPoints += hit.score;
    if (after == 0) {
      _closeVisit(s, _turnPoints);
      _legWon(p);
    } else if (turn.length == 3) {
      _closeVisit(s, _turnPoints);
      endTurn();
      _beginTurn();
    }
  }

  void _beginTurn() {
    _turnStart = remaining[current];
    _turnPoints = 0;
  }

  void _closeVisit(X01Stats s, int score) {
    s.visits++;
    if (score == 180) {
      s.ton80++;
    } else if (score >= 140) {
      s.ton40++;
    } else if (score >= 100) {
      s.tons++;
    }
    s.highestVisit = math.max(s.highestVisit, score);
  }

  void _legWon(int p) {
    final s = playerStats[p];
    s.legsWon++;
    s.checkouts++;
    // The leg ended in this turn, so the score it started with is the checkout.
    s.highestCheckout = math.max(s.highestCheckout, _turnStart);
    final darts = _legDarts[p];
    final best = s.bestLeg;
    s.bestLeg = best == null ? darts : math.min(best, darts);

    legs[p]++;
    if (legs[p] >= legsToWin) {
      sets[p]++;
      if (sets[p] >= setsToWin) {
        finish(p);
        return;
      }
      for (var i = 0; i < playerCount; i++) {
        legs[i] = 0;
      }
      event = GameEvent.setWon;
    } else {
      event = GameEvent.legWon;
    }

    // Next leg: everyone back to the start score, the next player begins.
    lastTurns[p] = List.of(turn);
    lastBust[p] = false;
    turn.clear();
    _legsPlayed++;
    for (var i = 0; i < playerCount; i++) {
      remaining[i] = startScore;
      _legDarts[i] = 0;
    }
    current = _legsPlayed % playerCount;
    _beginTurn();
  }

  @override
  List<Map<String, num>> stats() => [for (final s in playerStats) s.toMap()];
}
