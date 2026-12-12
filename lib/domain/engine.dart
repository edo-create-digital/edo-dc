import 'dart_hit.dart';

/// What the last dart caused. The screen turns it into a short message.
enum GameEvent {
  bust,
  legWon,
  setWon,
  matchWon,
  numberClosed,
  numberAssigned,
  becameKiller,
  lifeLost,
  eliminated,
}

/// Rules and running state of one game. A game is fully described by its settings and
/// the darts thrown so far: undo replays the darts (see `Match`).
abstract class GameEngine {
  GameEngine(this.playerCount)
    : lastTurns = List.generate(playerCount, (_) => <DartHit>[]),
      lastBust = List.filled(playerCount, false);

  final int playerCount;

  /// The player who throws next.
  int current = 0;

  /// The darts of the running turn.
  final List<DartHit> turn = [];

  /// The last finished turn of each player (empty before the first one).
  final List<List<DartHit>> lastTurns;

  /// Whether the last finished turn of each player was a bust.
  final List<bool> lastBust;

  bool finished = false;
  int? winner;

  /// Set by [apply]: what the dart caused, and for which player.
  GameEvent? event;
  int eventPlayer = 0;

  int get dartsLeft => 3 - turn.length;

  /// Counts one dart of the [current] player.
  void apply(DartHit hit);

  /// Numbers for history and statistics, one map per player.
  List<Map<String, num>> stats();

  /// Closes the running turn and passes to the next player.
  void endTurn({bool bust = false}) {
    lastTurns[current] = List.of(turn);
    lastBust[current] = bust;
    turn.clear();
    current = nextPlayer();
  }

  /// Ends the game; the running turn becomes the winner's last turn.
  void finish(int player) {
    lastTurns[current] = List.of(turn);
    lastBust[current] = false;
    turn.clear();
    finished = true;
    winner = player;
    event = GameEvent.matchWon;
    eventPlayer = player;
  }

  int nextPlayer() => (current + 1) % playerCount;
}
