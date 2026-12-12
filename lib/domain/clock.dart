import 'dart_hit.dart';
import 'engine.dart';

/// Around the Clock: hit 1 to 20 in order, then the bull. Single, double and triple all
/// count as a hit; for the bull the outer bull counts too. Three darts per turn.
class ClockEngine extends GameEngine {
  ClockEngine({required int players})
    : targets = List.filled(players, 1),
      darts = List.filled(players, 0),
      hits = List.filled(players, 0),
      super(players);

  /// Target value that stands for the bull.
  static const bullTarget = 21;

  /// The next number each player needs: 1–20, then [bullTarget].
  final List<int> targets;
  final List<int> darts;
  final List<int> hits;

  static String targetLabel(int target) => target >= bullTarget ? 'Bull' : '$target';

  @override
  void apply(DartHit hit) {
    if (finished) return;
    event = null;
    final p = current;
    eventPlayer = p;
    darts[p]++;
    turn.add(hit);

    final target = targets[p];
    final wanted = target == bullTarget ? 25 : target;
    if (!hit.isMiss && hit.number == wanted) {
      hits[p]++;
      if (target == bullTarget) {
        finish(p);
        return;
      }
      targets[p] = target + 1;
    }
    if (turn.length == 3) endTurn();
  }

  @override
  List<Map<String, num>> stats() => [
    for (var p = 0; p < playerCount; p++) {'darts': darts[p], 'hits': hits[p]},
  ];
}
