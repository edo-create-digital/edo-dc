import 'dart_hit.dart';

/// Every field a player can aim at, in the order the search tries them.
final List<DartHit> _targets = [
  for (var n = 20; n >= 1; n--) DartHit(n, 3),
  for (var n = 20; n >= 1; n--) DartHit(n, 1),
  DartHit.outerBull,
  for (var n = 20; n >= 1; n--) DartHit(n, 2),
  DartHit.bull,
];

/// Each dart used costs this much: a route with fewer darts leaves darts in hand.
const _perDart = 130;

/// How hard a dart is that only sets up the finish (smaller = easier).
int _setupCost(DartHit h) {
  if (h.number == 25) return h.multiplier == 1 ? 250 : 450;
  return switch (h.multiplier) {
    1 => 100,
    3 => h.number == 20 ? 290 : (h.number == 19 ? 295 : 300),
    _ => 350,
  };
}

/// Doubles players like to finish on come first.
const _doubleCost = {
  20: 200,
  16: 195,
  8: 215,
  18: 220,
  12: 220,
  10: 225,
  4: 230,
  14: 235,
  6: 240,
  2: 245,
  1: 260,
};

/// How hard the last dart is.
int _finishCost(DartHit h) {
  if (h.number == 25) return h.multiplier == 1 ? 250 : 430;
  return switch (h.multiplier) {
    1 => 100,
    3 => 300,
    _ => _doubleCost[h.number] ?? 250,
  };
}

/// The easiest way to finish [score] with at most [darts] darts, or null if there is none.
///
/// With [doubleOut] the last dart must be a double; the bullseye counts as one.
/// "Easiest" weighs the size of the fields and the number of darts, so 50 with three
/// darts in hand is "18, D16" and with one dart "Bull".
List<DartHit>? checkout(int score, int darts, {bool doubleOut = true}) {
  final highest = doubleOut ? 170 : 180;
  if (score < 1 || score > highest || darts < 1) return null;
  // A dart before the last one must leave something that can still be finished.
  final least = doubleOut ? 2 : 1;
  bool finishes(DartHit h, int rest) => h.score == rest && (!doubleOut || h.isDouble);

  List<DartHit>? best;
  var bestCost = 1 << 30;

  for (final f in _targets) {
    if (!finishes(f, score)) continue;
    final cost = _finishCost(f) + _perDart;
    if (cost < bestCost) {
      bestCost = cost;
      best = [f];
    }
  }
  if (darts < 2) return best;

  for (final a in _targets) {
    final afterA = score - a.score;
    if (afterA < least) continue;
    final costA = _setupCost(a);
    for (final f in _targets) {
      if (!finishes(f, afterA)) continue;
      final cost = costA + _finishCost(f) + 2 * _perDart;
      if (cost < bestCost) {
        bestCost = cost;
        best = [a, f];
      }
    }
    if (darts < 3) continue;
    for (final b in _targets) {
      final afterB = afterA - b.score;
      if (afterB < least) continue;
      final costB = costA + _setupCost(b);
      // No last dart costs less than 100: this pair cannot beat the best route.
      if (costB + 3 * _perDart + 100 >= bestCost) continue;
      for (final f in _targets) {
        if (!finishes(f, afterB)) continue;
        final cost = costB + _finishCost(f) + 3 * _perDart;
        if (cost < bestCost) {
          bestCost = cost;
          best = [a, b, f];
        }
      }
    }
  }
  return best;
}
