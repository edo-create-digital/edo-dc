import 'dart_hit.dart';
import 'engine.dart';

/// Killer, for two or more players.
///
/// First everyone throws for a number of their own: the first dart that lands in a
/// number nobody has yet. Then, with three darts per turn: hit the double of your own
/// number to become a killer. A killer takes a life from a player by hitting that
/// player's double – and loses one by hitting the own double again. The last player
/// with lives wins.
class KillerEngine extends GameEngine {
  KillerEngine({required int players, this.startLives = 3})
    : numbers = List.filled(players, 0),
      lives = List.filled(players, startLives),
      killer = List.filled(players, false),
      darts = List.filled(players, 0),
      super(players);

  final int startLives;

  /// The number of each player; 0 while the player has none yet.
  final List<int> numbers;
  final List<int> lives;
  final List<bool> killer;
  final List<int> darts;

  /// Whether players are still throwing for their numbers.
  bool get assigning => numbers.contains(0);

  @override
  int nextPlayer() {
    var next = current;
    for (var i = 0; i < playerCount; i++) {
      next = (next + 1) % playerCount;
      if (lives[next] > 0) return next;
    }
    return current;
  }

  @override
  void apply(DartHit hit) {
    if (finished) return;
    event = null;
    final p = current;
    eventPlayer = p;
    darts[p]++;

    if (assigning) {
      // Throw until a free number is hit; only the last three darts stay on show.
      if (turn.length == 3) turn.clear();
      turn.add(hit);
      final free = !hit.isMiss && hit.number <= 20 && !numbers.contains(hit.number);
      if (free) {
        numbers[p] = hit.number;
        endTurn();
        event = GameEvent.numberAssigned;
      }
      return;
    }

    turn.add(hit);
    if (hit.isDouble && hit.number <= 20) {
      final owner = numbers.indexOf(hit.number);
      if (owner == p) {
        if (killer[p]) {
          _loseLife(p);
        } else {
          killer[p] = true;
          event = GameEvent.becameKiller;
        }
      } else if (owner >= 0 && lives[owner] > 0 && killer[p]) {
        _loseLife(owner);
      }
    }

    var alive = 0;
    var last = p;
    for (var i = 0; i < playerCount; i++) {
      if (lives[i] > 0) {
        alive++;
        last = i;
      }
    }
    if (alive <= 1) {
      finish(last);
      return;
    }
    // Whoever takes the own last life is out at once.
    if (turn.length == 3 || lives[p] == 0) endTurn();
  }

  void _loseLife(int player) {
    lives[player]--;
    event = lives[player] == 0 ? GameEvent.eliminated : GameEvent.lifeLost;
    eventPlayer = player;
  }

  @override
  List<Map<String, num>> stats() => [
    for (var p = 0; p < playerCount; p++) {'darts': darts[p], 'lives': lives[p]},
  ];
}
