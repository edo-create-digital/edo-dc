import 'dart:convert';

import 'package:edo_dc/data/store.dart';
import 'package:edo_dc/domain/dart_hit.dart';
import 'package:edo_dc/domain/game_config.dart';
import 'package:edo_dc/domain/match.dart';
import 'package:edo_dc/domain/records.dart';
import 'package:edo_dc/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';

const config = GameConfig(
  mode: GameMode.x01,
  players: [PlayerSetup(name: 'Anna'), PlayerSetup(name: 'Bot Kneipe', bot: 'b2')],
  startScore: 40,
);

/// Anna finishes 40 with her first dart.
MatchRecord annaWins(DateTime at) {
  final m = Match(config)..throwDart(const DartHit(20, 2));
  return MatchRecord.fromMatch(m, at);
}

void main() {
  test('a finished game survives saving and loading', () {
    final record = annaWins(DateTime(2026, 12, 12, 20, 15));
    final data = AppData(history: [record], lastConfigs: {'x01': config});
    final loaded = AppData.fromJson(jsonDecode(jsonEncode(data.toJson())) as Json);

    final r = loaded.history.single;
    expect(r.id, record.id);
    expect(r.playedAt, record.playedAt);
    expect(r.winnerName, 'Anna');
    expect(r.config.title, '40 Double Out');
    expect(r.config.players[1].bot, 'b2');
    expect(r.stats[0]['highCheckout'], 40);
    expect(loaded.lastConfigs['x01']?.players.first.name, 'Anna');
  });

  test('statistics add up the games per person and leave bots out', () {
    final history = [annaWins(DateTime(2026, 12, 12)), annaWins(DateTime(2026, 12, 13))];
    final summaries = summarize(history, GameMode.x01);
    expect(summaries.length, 1);
    final anna = summaries.single;
    expect(anna.name, 'Anna');
    expect(anna.games, 2);
    expect(anna.wins, 2);
    expect(anna.value('darts'), 2);
    expect(anna.value('highCheckout'), 40);
    expect(anna.value('bestLeg'), 1);
    expect(anna.average, 120);
    expect(summarize(history, GameMode.cricket), isEmpty);
  });

  test('the app state saves what it changes', () async {
    final store = MemoryAppStore();
    final state = AppState(store);
    await state.load();
    expect(state.loaded, isTrue);

    await state.rememberConfig(config);
    expect(store.data.lastConfigs.keys, ['x01']);

    final record = annaWins(DateTime(2026, 12, 12));
    await state.addRecord(record);
    expect(store.data.history.length, 1);
    await state.deleteRecord(record.id);
    expect(store.data.history, isEmpty);
  });
}
