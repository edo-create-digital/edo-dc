import 'clock.dart';
import 'cricket.dart';
import 'dart_hit.dart';
import 'engine.dart';
import 'killer.dart';
import 'x01.dart';

enum GameMode { x01, clock, cricket, killer }

/// One seat at the board: a person or a bot.
class PlayerSetup {
  const PlayerSetup({required this.name, this.bot});

  factory PlayerSetup.fromJson(Json j) =>
      PlayerSetup(name: (j['name'] as String?) ?? '?', bot: j['bot'] as String?);

  final String name;

  /// Id of the bot level (see `bot.dart`); null for a person.
  final String? bot;

  bool get isBot => bot != null;

  Json toJson() => {'name': name, 'bot': bot};
}

/// Everything that is chosen before a game starts.
class GameConfig {
  const GameConfig({
    required this.mode,
    required this.players,
    this.startScore = 501,
    this.doubleOut = true,
    this.legsToWin = 1,
    this.setsToWin = 1,
    this.lives = 3,
  });

  factory GameConfig.fromJson(Json j) => GameConfig(
    mode: GameMode.values.firstWhere((m) => m.name == j['mode'], orElse: () => GameMode.x01),
    players: [for (final p in (j['players'] as List?) ?? const []) PlayerSetup.fromJson(p as Json)],
    startScore: (j['start'] as num?)?.toInt() ?? 501,
    doubleOut: (j['double_out'] as bool?) ?? true,
    legsToWin: (j['legs'] as num?)?.toInt() ?? 1,
    setsToWin: (j['sets'] as num?)?.toInt() ?? 1,
    lives: (j['lives'] as num?)?.toInt() ?? 3,
  );

  final GameMode mode;
  final List<PlayerSetup> players;

  /// X01: start score, finish rule and match length.
  final int startScore;
  final bool doubleOut;
  final int legsToWin;
  final int setsToWin;

  /// Killer: lives per player.
  final int lives;

  GameEngine createEngine() => switch (mode) {
    GameMode.x01 => X01Engine(
      players: players.length,
      startScore: startScore,
      doubleOut: doubleOut,
      legsToWin: legsToWin,
      setsToWin: setsToWin,
    ),
    GameMode.clock => ClockEngine(players: players.length),
    GameMode.cricket => CricketEngine(players: players.length),
    GameMode.killer => KillerEngine(players: players.length, startLives: lives),
  };

  /// Name of the game as shown in titles and in the history.
  String get title => switch (mode) {
    GameMode.x01 => '$startScore ${doubleOut ? 'Double Out' : 'Straight Out'}',
    GameMode.clock => 'Around the Clock',
    GameMode.cricket => 'Cricket',
    GameMode.killer => 'Killer',
  };

  Json toJson() => {
    'mode': mode.name,
    'players': [for (final p in players) p.toJson()],
    'start': startScore,
    'double_out': doubleOut,
    'legs': legsToWin,
    'sets': setsToWin,
    'lives': lives,
  };
}
