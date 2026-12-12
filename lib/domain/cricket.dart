import 'dart_hit.dart';
import 'engine.dart';

/// Cricket: close 20 down to 15 and the bull with three marks each (single 1, double 2,
/// triple 3; outer bull 1, bullseye 2). Marks beyond the third score the number's points
/// as long as an opponent still has it open. The winner has everything closed and at
/// least as many points as everyone else.
class CricketEngine extends GameEngine {
  CricketEngine({required int players})
    : marks = List.generate(players, (_) => List.filled(numbers.length, 0)),
      points = List.filled(players, 0),
      darts = List.filled(players, 0),
      super(players);

  static const numbers = [20, 19, 18, 17, 16, 15, 25];

  /// Marks per player and number (index into [numbers]), 0–3.
  final List<List<int>> marks;
  final List<int> points;
  final List<int> darts;

  bool allClosed(int player) => marks[player].every((m) => m >= 3);

  /// Whether every player has closed the number at [index].
  bool closedByAll(int index) {
    for (var p = 0; p < playerCount; p++) {
      if (marks[p][index] < 3) return false;
    }
    return true;
  }

  bool _openForOthers(int player, int index) {
    for (var p = 0; p < playerCount; p++) {
      if (p != player && marks[p][index] < 3) return true;
    }
    return false;
  }

  @override
  void apply(DartHit hit) {
    if (finished) return;
    event = null;
    final p = current;
    eventPlayer = p;
    darts[p]++;
    turn.add(hit);

    final index = hit.isMiss ? -1 : numbers.indexOf(hit.number);
    if (index >= 0) {
      for (var i = 0; i < hit.multiplier; i++) {
        if (marks[p][index] < 3) {
          marks[p][index]++;
          if (marks[p][index] == 3) event = GameEvent.numberClosed;
        } else if (_openForOthers(p, index)) {
          points[p] += hit.number;
        }
      }
    }

    final won = _winner(p);
    if (won != null) {
      finish(won);
      return;
    }
    if (turn.length == 3) endTurn();
  }

  int? _winner(int thrower) {
    if (allClosed(thrower)) {
      var ahead = true;
      for (var p = 0; p < playerCount; p++) {
        if (points[p] > points[thrower]) ahead = false;
      }
      if (ahead) return thrower;
    }
    // Everything closed by everyone: nobody can score any more, the most points win.
    for (var p = 0; p < playerCount; p++) {
      if (!allClosed(p)) return null;
    }
    var best = 0;
    for (var p = 1; p < playerCount; p++) {
      if (points[p] > points[best]) best = p;
    }
    return best;
  }

  @override
  List<Map<String, num>> stats() => [
    for (var p = 0; p < playerCount; p++)
      {
        'darts': darts[p],
        'points': points[p],
        'marks': marks[p].fold<int>(0, (sum, m) => sum + m),
      },
  ];
}
