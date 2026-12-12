import 'package:material_ui/material_ui.dart';

import '../../domain/game_config.dart';
import '../../domain/records.dart';
import '../../state/app_state.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';

/// 12.12.2026, 20:15
String formatDate(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}.${two(d.month)}.${d.year}, ${two(d.hour)}:${two(d.minute)}';
}

/// Every finished game, newest first.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  Future<void> _clear(BuildContext context) async {
    final state = AppScope.of(context);
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Verlauf löschen?'),
        content: const Text('Alle Spiele und damit auch die Statistik werden gelöscht.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Behalten')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Löschen')),
        ],
      ),
    );
    if (sure == true) await state.clearHistory();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final history = state.data.history;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Verlauf'),
        actions: [
          IconButton(
            tooltip: 'Verlauf löschen',
            onPressed: history.isEmpty ? null : () => _clear(context),
            icon: const Icon(Icons.delete_sweep),
          ),
        ],
      ),
      body: SafeArea(
        child: PageList(
          children: [
            if (history.isEmpty) const EdoCard(child: Text('Noch keine beendeten Spiele.')),
            for (final r in history) ...[
              _RecordCard(record: r, onDelete: () => state.deleteRecord(r.id)),
              const SizedBox(height: EdoSizes.gap),
            ],
          ],
        ),
      ),
    );
  }
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({required this.record, required this.onDelete});

  final MatchRecord record;
  final VoidCallback onDelete;

  /// The one number that says most about a player's game.
  String _line(int i) {
    final s = i < record.stats.length ? record.stats[i] : const <String, num>{};
    final darts = s['darts'] ?? 0;
    switch (record.config.mode) {
      case GameMode.x01:
        final average = darts == 0 ? 0.0 : (s['points'] ?? 0) * 3 / darts;
        return 'Schnitt ${formatDecimal(average)}, $darts Darts';
      case GameMode.clock:
        return '$darts Darts, ${s['hits'] ?? 0} Treffer';
      case GameMode.cricket:
        return '${s['points'] ?? 0} Punkte, $darts Darts';
      case GameMode.killer:
        return '${s['lives'] ?? 0} Leben, $darts Darts';
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final players = record.config.players;
    return EdoCard(
      padding: const EdgeInsets.fromLTRB(16, 8, 4, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  record.config.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium,
                ),
              ),
              IconButton(
                tooltip: 'Spiel löschen',
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
          Text(
            formatDate(record.playedAt),
            style: text.bodySmall?.copyWith(color: EdoColors.textMuted),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < players.length; i++)
            Padding(
              padding: const EdgeInsets.only(right: 12, bottom: 4),
              child: Row(
                children: [
                  Icon(
                    record.winner == i ? Icons.emoji_events : Icons.person_outline,
                    size: 18,
                    color: record.winner == i ? EdoColors.orangeText : EdoColors.textMuted,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${players[i].name}: ${_line(i)}',
                      style: text.bodyMedium?.copyWith(
                        fontWeight: record.winner == i ? FontWeight.w700 : FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
