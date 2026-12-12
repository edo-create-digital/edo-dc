import 'package:material_ui/material_ui.dart';

import '../../domain/bot.dart';
import '../../domain/game_config.dart';
import '../../state/app_state.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import 'game_screen.dart';

/// Before a game: who plays, and the options of the game.
class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key, required this.mode});

  final GameMode mode;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

/// One seat while it is being edited.
class _Seat {
  _Seat(String name, this.bot) : name = TextEditingController(text: name);

  final TextEditingController name;
  String? bot;
}

class _SetupScreenState extends State<SetupScreen> {
  static const _maxPlayers = 4;

  final List<_Seat> _seats = [];

  /// Seats taken out again; their text controllers are disposed with the screen.
  final List<_Seat> _removed = [];
  bool _initialised = false;

  int _startScore = 501;
  bool _doubleOut = true;
  int _legs = 1;
  int _sets = 1;
  int _lives = 3;

  int get _minPlayers => widget.mode == GameMode.killer ? 2 : 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialised) return;
    _initialised = true;
    // Start from the last setup of this game, so names and options come back.
    final last = AppScope.of(context).data.lastConfigs[widget.mode.name];
    if (last != null && last.players.length >= _minPlayers) {
      for (final p in last.players.take(_maxPlayers)) {
        _seats.add(_Seat(p.name, p.bot));
      }
      _startScore = const [301, 501, 701].contains(last.startScore) ? last.startScore : 501;
      _doubleOut = last.doubleOut;
      _legs = last.legsToWin;
      _sets = last.setsToWin;
      _lives = last.lives;
    } else {
      for (var i = 1; i <= _minPlayers; i++) {
        _seats.add(_Seat('Spieler $i', null));
      }
    }
  }

  @override
  void dispose() {
    for (final s in [..._seats, ..._removed]) {
      s.name.dispose();
    }
    super.dispose();
  }

  /// Why the game cannot start yet, or null.
  String? get _problem {
    if (_seats.length < _minPlayers) return 'Killer braucht mindestens zwei Spieler.';
    if (_seats.every((s) => s.bot != null)) return 'Mindestens ein Mensch muss mitspielen.';
    return null;
  }

  void _startGame() {
    final players = <PlayerSetup>[];
    final used = <String>{};
    for (var i = 0; i < _seats.length; i++) {
      final seat = _seats[i];
      final typed = seat.name.text.trim();
      var name = seat.bot != null
          ? 'Bot ${botLevelOf(seat.bot).name}'
          : (typed.isEmpty ? 'Spieler ${i + 1}' : typed);
      // Statistics go by name: two seats must not share one.
      for (var n = 2; used.contains(name); n++) {
        name = '${name.replaceFirst(RegExp(r' \(\d+\)$'), '')} ($n)';
      }
      used.add(name);
      players.add(PlayerSetup(name: name, bot: seat.bot));
    }
    final config = GameConfig(
      mode: widget.mode,
      players: players,
      startScore: _startScore,
      doubleOut: _doubleOut,
      legsToWin: _legs,
      setsToWin: _sets,
      lives: _lives,
    );
    AppScope.of(context).rememberConfig(config);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => GameScreen(config: config)),
    );
  }

  String get _title => switch (widget.mode) {
    GameMode.x01 => 'X01',
    GameMode.clock => 'Around the Clock',
    GameMode.cricket => 'Cricket',
    GameMode.killer => 'Killer',
  };

  String get _rules => switch (widget.mode) {
    GameMode.x01 =>
      'Jeder wirft drei Darts und zieht die Punkte ab. Wer genau auf null kommt, gewinnt das Leg.',
    GameMode.clock =>
      'Die Zahlen 1 bis 20 der Reihe nach treffen, zum Schluss das Bull. '
          'Single, Double und Triple zählen gleich.',
    GameMode.cricket =>
      '20 bis 15 und das Bull je dreimal treffen (Double zählt zwei, Triple drei). '
          'Weitere Treffer geben Punkte, solange ein Gegner das Feld offen hat.',
    GameMode.killer =>
      'Erst wirft jeder seine eigene Zahl aus. Wer das Double der eigenen Zahl trifft, '
          'wird Killer und nimmt den anderen mit deren Double ein Leben. '
          'Das eigene Double kostet einen Killer selbst ein Leben.',
  };

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final problem = _problem;
    return Scaffold(
      appBar: AppBar(title: Text(_title)),
      body: SafeArea(
        child: PageList(
          children: [
            Text(_rules, style: text.bodyMedium?.copyWith(color: EdoColors.textMuted)),
            const SectionTitle('Spieler'),
            for (var i = 0; i < _seats.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              _seatCard(i),
            ],
            const SizedBox(height: EdoSizes.gap),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('add-player'),
                    onPressed: _seats.length >= _maxPlayers
                        ? null
                        : () => setState(
                            () => _seats.add(_Seat('Spieler ${_seats.length + 1}', null)),
                          ),
                    icon: const Icon(Icons.person_add),
                    label: const Text('Spieler'),
                  ),
                ),
                const SizedBox(width: EdoSizes.gap),
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('add-bot'),
                    onPressed: _seats.length >= _maxPlayers
                        ? null
                        : () => setState(() => _seats.add(_Seat('', 'b2'))),
                    icon: const Icon(Icons.smart_toy),
                    label: const Text('Bot'),
                  ),
                ),
              ],
            ),
            ..._options(),
            const SizedBox(height: EdoSizes.gap * 2),
            if (problem != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(problem, style: text.bodyMedium?.copyWith(color: EdoColors.danger)),
              ),
            FilledButton.icon(
              key: const Key('start-game'),
              onPressed: problem == null ? _startGame : null,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Spiel starten'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _seatCard(int index) {
    final seat = _seats[index];
    final bot = seat.bot;
    return EdoCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: [
          PlayerBadge(name: seat.name.text, isBot: bot != null, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: bot == null
                ? TextField(
                    key: Key('player-name-$index'),
                    controller: seat.name,
                    decoration: InputDecoration(
                      labelText: 'Spieler ${index + 1}',
                      border: InputBorder.none,
                    ),
                    onChanged: (_) => setState(() {}),
                  )
                : PopupMenuButton<String>(
                    initialValue: bot,
                    onSelected: (id) => setState(() => seat.bot = id),
                    itemBuilder: (_) => [
                      for (final b in botLevels)
                        PopupMenuItem(value: b.id, child: Text('${b.name} · Schnitt ${b.average}')),
                    ],
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              'Bot ${botLevelOf(bot).name} · Schnitt ${botLevelOf(bot).average}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const Icon(Icons.arrow_drop_down),
                        ],
                      ),
                    ),
                  ),
          ),
          IconButton(
            tooltip: 'Entfernen',
            onPressed: _seats.length <= _minPlayers
                ? null
                : () => setState(() => _removed.add(_seats.removeAt(index))),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
    );
  }

  List<Widget> _options() => switch (widget.mode) {
    GameMode.x01 => [
      const SectionTitle('Startpunkte'),
      SegmentedButton<int>(
        segments: const [
          ButtonSegment(value: 301, label: Text('301')),
          ButtonSegment(value: 501, label: Text('501')),
          ButtonSegment(value: 701, label: Text('701')),
        ],
        selected: {_startScore},
        onSelectionChanged: (s) => setState(() => _startScore = s.first),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: _doubleOut,
        title: const Text('Double Out'),
        subtitle: const Text('Das Leg endet nur mit einem Double. Das Bull zählt als Double.'),
        onChanged: (v) => setState(() => _doubleOut = v),
      ),
      const SectionTitle('Legs zum Satzgewinn'),
      _counts(const [1, 2, 3, 5], _legs, (v) => _legs = v),
      const SectionTitle('Sätze zum Sieg'),
      _counts(const [1, 2, 3], _sets, (v) => _sets = v),
    ],
    GameMode.killer => [
      const SectionTitle('Leben'),
      _counts(const [3, 5], _lives, (v) => _lives = v),
    ],
    GameMode.clock || GameMode.cricket => const [],
  };

  Widget _counts(List<int> values, int selected, void Function(int) assign) =>
      SegmentedButton<int>(
        segments: [for (final v in values) ButtonSegment(value: v, label: Text('$v'))],
        // A saved value that is no longer offered must not break the button.
        selected: {values.contains(selected) ? selected : values.first},
        onSelectionChanged: (s) => setState(() => assign(s.first)),
      );
}
