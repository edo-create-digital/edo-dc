import 'dart:math' as math;

import 'dart_hit.dart';
import 'game_config.dart';
import 'match.dart';

/// A finished game as it is kept in the history.
class MatchRecord {
  const MatchRecord({
    required this.id,
    required this.playedAt,
    required this.config,
    required this.winner,
    required this.stats,
  });

  factory MatchRecord.fromMatch(Match match, DateTime now) => MatchRecord(
    id: '${now.microsecondsSinceEpoch}',
    playedAt: now,
    config: match.config,
    winner: match.engine.winner,
    stats: match.engine.stats(),
  );

  factory MatchRecord.fromJson(Json j) => MatchRecord(
    id: '${j['id']}',
    playedAt: DateTime.tryParse('${j['played_at']}') ?? DateTime.fromMillisecondsSinceEpoch(0),
    config: GameConfig.fromJson(j['config'] as Json),
    winner: (j['winner'] as num?)?.toInt(),
    stats: [
      for (final s in (j['stats'] as List?) ?? const [])
        {for (final e in (s as Map).entries) '${e.key}': e.value as num},
    ],
  );

  final String id;
  final DateTime playedAt;
  final GameConfig config;

  /// Index into the players of [config]; null if the game has no winner.
  final int? winner;

  /// Numbers per player, in the order of the players. The keys depend on the game.
  final List<Map<String, num>> stats;

  String? get winnerName {
    final w = winner;
    return w == null || w >= config.players.length ? null : config.players[w].name;
  }

  Json toJson() => {
    'id': id,
    'played_at': playedAt.toIso8601String(),
    'config': config.toJson(),
    'winner': winner,
    'stats': stats,
  };
}

/// One person's games in one game mode, added up.
class PlayerSummary {
  PlayerSummary(this.name);

  final String name;
  int games = 0;
  int wins = 0;

  /// Sums of the numbers of all games; for [_highest] and [_lowest] the best value.
  final Map<String, num> totals = {};

  static const _highest = {'highVisit', 'highCheckout'};
  static const _lowest = {'bestLeg'};

  num value(String key) => totals[key] ?? 0;

  /// Points per three darts over all games.
  double get average => value('darts') == 0 ? 0 : value('points') * 3 / value('darts');

  void add(Map<String, num> stats, {required bool won}) {
    games++;
    if (won) wins++;
    for (final e in stats.entries) {
      final old = totals[e.key];
      if (old == null) {
        totals[e.key] = e.value;
      } else if (_highest.contains(e.key)) {
        totals[e.key] = math.max(old, e.value);
      } else if (_lowest.contains(e.key)) {
        totals[e.key] = math.min(old, e.value);
      } else {
        totals[e.key] = old + e.value;
      }
    }
  }
}

/// Adds up the games of [mode] per person (bots are left out), most games first.
List<PlayerSummary> summarize(List<MatchRecord> records, GameMode mode) {
  final byName = <String, PlayerSummary>{};
  for (final r in records) {
    if (r.config.mode != mode) continue;
    for (var i = 0; i < r.config.players.length && i < r.stats.length; i++) {
      final player = r.config.players[i];
      if (player.isBot) continue;
      byName.putIfAbsent(player.name, () => PlayerSummary(player.name)).add(
        r.stats[i],
        won: r.winner == i,
      );
    }
  }
  return byName.values.toList()..sort((a, b) => b.games.compareTo(a.games));
}
