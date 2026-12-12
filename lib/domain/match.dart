import 'dart_hit.dart';
import 'engine.dart';
import 'game_config.dart';

/// A running game: the settings, the darts thrown so far and the state they lead to.
///
/// Undo removes darts and replays the rest, so the state after an undo is exactly the
/// state the game had before.
class Match {
  Match(this.config) : engine = config.createEngine();

  final GameConfig config;
  GameEngine engine;

  final List<DartHit> _hits = [];
  final List<int> _throwers = [];

  int get dartCount => _hits.length;
  bool get canUndo => _hits.isNotEmpty;

  void throwDart(DartHit hit) {
    if (engine.finished) return;
    _throwers.add(engine.current);
    _hits.add(hit);
    engine.apply(hit);
  }

  /// Takes back the last dart of a person. Darts a bot threw after it go with it: the
  /// bot throws again when it is its turn.
  void undo() {
    if (_hits.isEmpty) return;
    _hits.removeLast();
    var thrower = _throwers.removeLast();
    while (config.players[thrower].isBot && _hits.isNotEmpty) {
      _hits.removeLast();
      thrower = _throwers.removeLast();
    }
    engine = config.createEngine();
    for (final hit in _hits) {
      engine.apply(hit);
    }
    engine.event = null;
  }
}
