import 'package:material_ui/material_ui.dart';

import '../../domain/game_config.dart';
import '../../domain/records.dart';
import '../../state/app_state.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';

/// Short names of the games for buttons.
String modeLabel(GameMode mode) => switch (mode) {
  GameMode.x01 => 'X01',
  GameMode.clock => 'Clock',
  GameMode.cricket => 'Cricket',
  GameMode.killer => 'Killer',
};

/// All finished games of one game mode, added up per person.
class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  GameMode _mode = GameMode.x01;

  @override
  Widget build(BuildContext context) {
    final summaries = summarize(AppScope.of(context).data.history, _mode);
    return Scaffold(
      appBar: AppBar(title: const Text('Statistik')),
      body: SafeArea(
        child: PageList(
          children: [
            SegmentedButton<GameMode>(
              showSelectedIcon: false,
              segments: [
                for (final m in GameMode.values) ButtonSegment(value: m, label: Text(modeLabel(m))),
              ],
              selected: {_mode},
              onSelectionChanged: (s) => setState(() => _mode = s.first),
            ),
            const SizedBox(height: EdoSizes.gap),
            if (summaries.isEmpty)
              const EdoCard(child: Text('Noch keine beendeten Spiele in diesem Modus.')),
            for (final s in summaries) ...[
              _SummaryCard(summary: s, mode: _mode),
              const SizedBox(height: EdoSizes.gap),
            ],
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.summary, required this.mode});

  final PlayerSummary summary;
  final GameMode mode;

  /// The numbers worth showing for [mode], as label and value.
  List<(String, String)> _values() {
    final s = summary;
    final darts = s.value('darts');
    switch (mode) {
      case GameMode.x01:
        final atDouble = s.value('dartsAtDouble');
        final bestLeg = s.totals['bestLeg'];
        return [
          ('Schnitt (3 Darts)', formatDecimal(s.average)),
          ('100+', '${s.value('tons')}'),
          ('140+', '${s.value('ton40')}'),
          ('180', '${s.value('ton80')}'),
          ('Höchste Aufnahme', '${s.value('highVisit')}'),
          ('Höchstes Finish', '${s.value('highCheckout')}'),
          ('Legs gewonnen', '${s.value('legsWon')}'),
          ('Darts auf Double', '$atDouble'),
          (
            'Doppelquote',
            atDouble == 0 ? '–' : '${formatDecimal(s.value('checkouts') * 100 / atDouble)} %',
          ),
          ('Bestes Leg', bestLeg == null ? '–' : '$bestLeg Darts'),
        ];
      case GameMode.clock:
        return [
          ('Darts', '$darts'),
          ('Treffer', '${s.value('hits')}'),
          (
            'Trefferquote',
            darts == 0 ? '–' : '${formatDecimal(s.value('hits') * 100 / darts)} %',
          ),
        ];
      case GameMode.cricket:
        return [
          ('Darts', '$darts'),
          ('Punkte', '${s.value('points')}'),
          ('Treffer pro Dart', darts == 0 ? '–' : formatDecimal(s.value('marks') / darts, 2)),
        ];
      case GameMode.killer:
        return [('Darts', '$darts'), ('Leben am Ende', '${s.value('lives')}')];
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return EdoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PlayerBadge(name: summary.name),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  summary.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${summary.games} ${summary.games == 1 ? 'Spiel' : 'Spiele'}, '
            '${summary.wins} gewonnen',
            style: text.bodyMedium?.copyWith(color: EdoColors.textMuted),
          ),
          const Divider(height: 20),
          for (final (label, value) in _values())
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Expanded(child: Text(label, style: text.bodyMedium)),
                  const SizedBox(width: 12),
                  Text(value, style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
