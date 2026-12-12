import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/board.dart';
import '../../domain/bot.dart';
import '../../domain/checkout.dart';
import '../../domain/clock.dart';
import '../../domain/cricket.dart';
import '../../domain/dart_hit.dart';
import '../../domain/engine.dart';
import '../../domain/game_config.dart';
import '../../domain/killer.dart';
import '../../domain/match.dart';
import '../../domain/records.dart';
import '../../domain/x01.dart';
import '../../state/app_state.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import '../widgets/dart_board.dart';

/// The game itself: scores at the top, the board to tap on below.
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.config,
    this.random,
    this.botDelay = const Duration(milliseconds: 900),
  });

  final GameConfig config;

  /// Source of chance for the bots; fixed in tests.
  final math.Random? random;

  /// Pause before each dart of a bot, so its turn can be followed.
  final Duration botDelay;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late Match _match;
  late List<Bot?> _bots;
  Timer? _botTimer;

  /// Where the darts of the turn on show sit on the board; null = off the board.
  final List<Offset?> _marks = [];

  /// What the last dart caused, in words.
  String? _message;
  bool _resultOpen = false;

  GameEngine get _engine => _match.engine;
  List<PlayerSetup> get _players => widget.config.players;
  bool get _botToThrow => !_engine.finished && _players[_engine.current].isBot;

  @override
  void initState() {
    super.initState();
    _startMatch();
  }

  @override
  void dispose() {
    _botTimer?.cancel();
    super.dispose();
  }

  void _startMatch() {
    _botTimer?.cancel();
    _match = Match(widget.config);
    _bots = [for (final p in _players) p.isBot ? Bot(botLevelOf(p.bot), widget.random) : null];
    _marks.clear();
    _message = null;
    _scheduleBot();
  }

  // --- throwing --------------------------------------------------------------------

  void _scheduleBot() {
    _botTimer?.cancel();
    _botTimer = null;
    if (_botToThrow) _botTimer = Timer(widget.botDelay, _botThrow);
  }

  void _botThrow() {
    if (!mounted || !_botToThrow) return;
    final bot = _bots[_engine.current];
    if (bot == null) return;
    final hit = bot.throwAt(bot.target(_engine)).hit;
    Offset? mark;
    if (!hit.isMiss) {
      // The bot throws at a real board; on the board for tapping its dart is shown in
      // the middle of the field it hit.
      final c = BoardLayout.input.centerOf(hit);
      mark = Offset(c.dx, c.dy);
    }
    _register(hit, mark);
  }

  void _onBoardTap(Offset position) {
    if (_engine.finished || _botToThrow) return;
    HapticFeedback.selectionClick();
    final hit = BoardLayout.input.hitAt(position.dx, position.dy);
    _register(hit, hit.isMiss ? null : position);
  }

  void _onMiss() {
    if (_engine.finished || _botToThrow) return;
    _register(DartHit.miss, null);
  }

  void _register(DartHit hit, Offset? mark) {
    setState(() {
      // The marks of a finished turn stay until the next turn begins.
      if (_engine.turn.isEmpty || _marks.length >= 3) _marks.clear();
      _match.throwDart(hit);
      _marks.add(mark);
      _message = _eventMessage();
    });
    if (_engine.event == GameEvent.bust) HapticFeedback.heavyImpact();
    if (_engine.finished) {
      _showResult();
    } else {
      _scheduleBot();
    }
  }

  void _undo() {
    if (!_match.canUndo) return;
    _botTimer?.cancel();
    setState(() {
      _match.undo();
      final shown = _engine.turn.length;
      if (_marks.length > shown) _marks.removeRange(shown, _marks.length);
      _message = null;
    });
    _scheduleBot();
  }

  String? _eventMessage() {
    final e = _engine;
    final event = e.event;
    if (event == null) return null;
    final name = _players[e.eventPlayer].name;
    return switch (event) {
      GameEvent.bust => 'Überworfen: $name bleibt stehen',
      GameEvent.legWon => 'Leg für $name',
      GameEvent.setWon => 'Satz für $name',
      GameEvent.matchWon => '$name gewinnt',
      GameEvent.numberClosed => '$name macht ein Feld zu',
      GameEvent.numberAssigned =>
        e is KillerEngine ? '$name spielt auf die ${e.numbers[e.eventPlayer]}' : null,
      GameEvent.becameKiller => '$name ist jetzt Killer',
      GameEvent.lifeLost => '$name verliert ein Leben',
      GameEvent.eliminated => '$name ist raus',
    };
  }

  // --- end, restart, leaving -------------------------------------------------------

  Future<void> _showResult() async {
    if (_resultOpen) return;
    _resultOpen = true;
    final winner = _engine.winner;
    final action = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(winner == null ? 'Spiel beendet' : '${_players[winner].name} gewinnt'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < _players.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('${_players[i].name}: ${_resultOf(_engine, i)}'),
              ),
          ],
        ),
        actions: [
          TextButton(
            key: const Key('result-undo'),
            onPressed: () => Navigator.pop(ctx, 'undo'),
            child: const Text('Zurücknehmen'),
          ),
          TextButton(
            key: const Key('result-done'),
            onPressed: () => Navigator.pop(ctx, 'done'),
            child: const Text('Fertig'),
          ),
          FilledButton(
            key: const Key('result-again'),
            onPressed: () => Navigator.pop(ctx, 'again'),
            child: const Text('Nochmal'),
          ),
        ],
      ),
    );
    _resultOpen = false;
    if (!mounted) return;
    switch (action) {
      case 'undo':
        _undo();
      case 'again':
        _saveRecord();
        setState(_startMatch);
      default:
        _saveRecord();
        Navigator.of(context).pop();
    }
  }

  String _resultOf(GameEngine e, int i) {
    if (e is X01Engine) {
      final s = e.playerStats[i];
      final best = s.bestLeg;
      return 'Schnitt ${formatDecimal(s.average)}, ${s.darts} Darts'
          '${s.highestCheckout > 0 ? ', Finish ${s.highestCheckout}' : ''}'
          '${best != null ? ', bestes Leg $best Darts' : ''}';
    }
    if (e is ClockEngine) return '${e.darts[i]} Darts, ${e.hits[i]} Treffer';
    if (e is CricketEngine) return '${e.points[i]} Punkte, ${e.darts[i]} Darts';
    if (e is KillerEngine) return '${e.lives[i]} Leben, ${e.darts[i]} Darts';
    return '';
  }

  void _saveRecord() {
    AppScope.of(context).addRecord(MatchRecord.fromMatch(_match, DateTime.now()));
  }

  Future<bool> _ask(String title, String body, String yes, String no) async {
    final answer = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(no)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(yes)),
        ],
      ),
    );
    return answer ?? false;
  }

  Future<void> _confirmLeave() async {
    final leave = await _ask(
      'Spiel abbrechen?',
      'Das laufende Spiel wird nicht gespeichert.',
      'Abbrechen',
      'Weiterspielen',
    );
    if (leave && mounted) Navigator.of(context).pop();
  }

  Future<void> _confirmRestart() async {
    final restart = await _ask(
      'Neu starten?',
      'Das laufende Spiel wird verworfen.',
      'Neu starten',
      'Weiterspielen',
    );
    if (restart && mounted) setState(_startMatch);
  }

  // --- layout ----------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final inPlay = _match.canUndo && !_engine.finished;
    return PopScope<Object?>(
      // Leaving a running game asks first.
      canPop: !inPlay,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.config.title),
          actions: [
            IconButton(
              key: const Key('restart'),
              tooltip: 'Neu starten',
              onPressed: inPlay ? _confirmRestart : null,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, c) => c.maxWidth > c.maxHeight ? _wide(c) : _tall(c),
          ),
        ),
      ),
    );
  }

  /// Phone upright: everything in one column, the board as large as the width allows.
  Widget _tall(BoxConstraints c) {
    final board = math.max(240.0, math.min(c.maxWidth, c.maxHeight * 0.58));
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(EdoSizes.pagePad, 4, EdoSizes.pagePad, EdoSizes.pagePad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _scoreboard(),
          const SizedBox(height: 8),
          _turnCard(),
          const SizedBox(height: 8),
          SizedBox(height: board, child: _board()),
          const SizedBox(height: 8),
          _buttons(),
        ],
      ),
    );
  }

  /// Landscape, tablet, PC: scores on the left, the board on the right.
  Widget _wide(BoxConstraints c) {
    final board = math.min(c.maxHeight, c.maxWidth * 0.55);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(EdoSizes.pagePad),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _scoreboard(),
                const SizedBox(height: 8),
                _turnCard(),
                const SizedBox(height: 8),
                _buttons(),
              ],
            ),
          ),
        ),
        SizedBox(
          width: board,
          height: board,
          child: Padding(padding: const EdgeInsets.all(8), child: _board()),
        ),
      ],
    );
  }

  Widget _board() => DartBoard(
    key: const Key('board'),
    onTap: _onBoardTap,
    marks: _marks,
    highlight: _highlight(),
    enabled: !_engine.finished && !_botToThrow,
  );

  /// The number the player at the board has to hit, where the game has one.
  int? _highlight() {
    final e = _engine;
    if (e.finished) return null;
    if (e is ClockEngine) {
      final target = e.targets[e.current];
      return target >= ClockEngine.bullTarget ? 25 : target;
    }
    if (e is KillerEngine && !e.assigning) return e.numbers[e.current];
    return null;
  }

  Widget _buttons() {
    final canThrow = !_engine.finished && !_botToThrow;
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            key: const Key('miss'),
            onPressed: canThrow ? _onMiss : null,
            icon: const Icon(Icons.close),
            label: const Text('Daneben'),
          ),
        ),
        const SizedBox(width: EdoSizes.gap),
        Expanded(
          child: FilledButton.icon(
            key: const Key('undo'),
            onPressed: _match.canUndo ? _undo : null,
            icon: const Icon(Icons.undo),
            label: const Text('Zurück'),
          ),
        ),
      ],
    );
  }

  /// The three darts of the running turn, what just happened and what to do next.
  Widget _turnCard() {
    final e = _engine;
    final text = Theme.of(context).textTheme;
    final message = _message;
    final route = e is X01Engine && !e.finished
        ? checkout(e.remaining[e.current], e.dartsLeft, doubleOut: e.doubleOut)
        : null;
    final String hint;
    if (e.finished) {
      hint = 'Spiel beendet';
    } else if (_botToThrow) {
      hint = '${_players[e.current].name} wirft …';
    } else if (route != null) {
      hint = 'Checkout: ${route.map((h) => h.label).join(' · ')}';
    } else {
      hint = _hint(e);
    }
    return EdoCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                _DartSlot(label: i < e.turn.length ? e.turn[i].label : null),
              ],
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  e is X01Engine
                      ? 'Aufnahme ${e.turnPoints}'
                      : 'Dart ${math.min(e.turn.length + 1, 3)} von 3',
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium,
                ),
              ),
            ],
          ),
          if (message != null) ...[
            const SizedBox(height: 8),
            Text(
              message,
              key: const Key('message'),
              style: text.bodyMedium?.copyWith(
                color: EdoColors.orangeText,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            hint,
            key: const Key('hint'),
            style: text.bodyMedium?.copyWith(color: EdoColors.textMuted),
          ),
        ],
      ),
    );
  }

  String _hint(GameEngine e) {
    final name = _players[e.current].name;
    if (e is X01Engine) return '$name wirft, Rest ${e.remaining[e.current]}';
    if (e is ClockEngine) {
      final target = e.targets[e.current];
      return target >= ClockEngine.bullTarget ? '$name braucht das Bull' : '$name braucht die $target';
    }
    if (e is KillerEngine) {
      if (e.assigning) return '$name wirft die eigene Zahl aus';
      return e.killer[e.current]
          ? '$name ist Killer: das Double eines Gegners treffen'
          : '$name braucht das Double ${e.numbers[e.current]}';
    }
    return '$name wirft';
  }

  Widget _scoreboard() {
    final e = _engine;
    if (e is CricketEngine) return _CricketBoard(engine: e, players: _players);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < _players.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(child: _panel(e, i)),
          ],
        ],
      ),
    );
  }

  Widget _panel(GameEngine e, int i) {
    var main = '';
    var label = '';
    var faded = false;
    final lines = <String>[];
    if (e is X01Engine) {
      main = '${e.remaining[i]}';
      label = 'Rest';
      lines.add('Schnitt ${formatDecimal(e.playerStats[i].average)}');
      if (e.setsToWin > 1) {
        lines.add('Sätze ${e.sets[i]} · Legs ${e.legs[i]}');
      } else if (e.legsToWin > 1) {
        lines.add('Legs ${e.legs[i]}');
      }
    } else if (e is ClockEngine) {
      main = e.finished && e.winner == i ? 'Fertig' : ClockEngine.targetLabel(e.targets[i]);
      label = 'Ziel';
      lines.add('${e.darts[i]} Darts');
    } else if (e is KillerEngine) {
      main = '${e.lives[i]}';
      label = 'Leben';
      lines.add(e.numbers[i] == 0 ? 'noch keine Zahl' : 'Zahl ${e.numbers[i]}');
      if (e.killer[i]) lines.add('Killer');
      faded = e.lives[i] == 0;
    }
    final last = e.lastTurns[i];
    if (last.isNotEmpty) {
      lines.add(e.lastBust[i] ? 'Überworfen' : last.map((h) => h.label).join(' '));
    }
    return _PlayerPanel(
      key: Key('panel-$i'),
      name: _players[i].name,
      isBot: _players[i].isBot,
      active: !e.finished && e.current == i,
      won: e.finished && e.winner == i,
      faded: faded,
      main: main,
      label: label,
      lines: lines,
    );
  }
}

/// One of the three darts of a turn.
class _DartSlot extends StatelessWidget {
  const _DartSlot({required this.label});

  final String? label;

  @override
  Widget build(BuildContext context) => Container(
    width: 56,
    height: 40,
    alignment: Alignment.center,
    padding: const EdgeInsets.symmetric(horizontal: 4),
    decoration: BoxDecoration(
      color: label == null ? EdoColors.sand : EdoColors.peach,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: EdoColors.cardBorder),
    ),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        label ?? '',
        style: const TextStyle(
          fontFamily: 'Poppins',
          fontWeight: FontWeight.w700,
          fontSize: 16,
          color: EdoColors.text,
        ),
      ),
    ),
  );
}

/// One player on the scoreboard: the big number of the game and a few lines below.
class _PlayerPanel extends StatelessWidget {
  const _PlayerPanel({
    super.key,
    required this.name,
    required this.isBot,
    required this.active,
    required this.won,
    required this.faded,
    required this.main,
    required this.label,
    required this.lines,
  });

  final String name;
  final bool isBot;
  final bool active;
  final bool won;
  final bool faded;
  final String main;
  final String label;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: EdoColors.textMuted);
    final marked = active || won;
    return Opacity(
      opacity: faded ? 0.45 : 1.0,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: active ? EdoColors.peach : EdoColors.card,
          borderRadius: BorderRadius.circular(EdoSizes.radiusChip),
          border: Border.all(
            color: marked ? EdoColors.orange : EdoColors.cardBorder,
            width: marked ? 2.0 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                PlayerBadge(name: name, isBot: isBot, size: 22),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                if (won) const Icon(Icons.emoji_events, size: 18, color: EdoColors.orangeText),
              ],
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(main, style: text.headlineMedium),
            ),
            Text(label, style: muted),
            for (final line in lines)
              Text(line, maxLines: 1, overflow: TextOverflow.ellipsis, style: muted),
          ],
        ),
      ),
    );
  }
}

/// Cricket scoreboard: one row per number, one column per player.
class _CricketBoard extends StatelessWidget {
  const _CricketBoard({required this.engine, required this.players});

  final CricketEngine engine;
  final List<PlayerSetup> players;

  static const _labelWidth = 48.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final active = engine.finished ? -1 : engine.current;

    Widget cell(int player, Widget child) => Expanded(
      child: Container(
        height: 26,
        alignment: Alignment.center,
        color: player == active ? EdoColors.peach : null,
        child: child,
      ),
    );

    Widget rowLabel(String label, TextStyle? style) => SizedBox(
      width: _labelWidth,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(label, style: style),
      ),
    );

    return EdoCard(
      padding: const EdgeInsets.all(8),
      child: Column(
        children: [
          Row(
            children: [
              const SizedBox(width: _labelWidth),
              for (var p = 0; p < players.length; p++)
                cell(
                  p,
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Text(
                      players[p].name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
            ],
          ),
          for (var n = 0; n < CricketEngine.numbers.length; n++)
            Row(
              children: [
                rowLabel(
                  CricketEngine.numbers[n] == 25 ? 'Bull' : '${CricketEngine.numbers[n]}',
                  text.titleMedium?.copyWith(
                    color: engine.closedByAll(n) ? EdoColors.textMuted : EdoColors.text,
                  ),
                ),
                for (var p = 0; p < players.length; p++) cell(p, _MarkSign(engine.marks[p][n])),
              ],
            ),
          const Divider(height: 12),
          Row(
            children: [
              rowLabel('Punkte', text.bodySmall),
              for (var p = 0; p < players.length; p++)
                cell(
                  p,
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('${engine.points[p]}', style: text.titleMedium),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Cricket marks: one hit "/", two "X", three closed.
class _MarkSign extends StatelessWidget {
  const _MarkSign(this.marks);

  final int marks;

  static const _style = TextStyle(
    fontFamily: 'Poppins',
    fontWeight: FontWeight.w700,
    fontSize: 16,
    color: EdoColors.text,
  );

  @override
  Widget build(BuildContext context) => switch (marks) {
    0 => const SizedBox(),
    1 => const Text('/', style: _style),
    2 => const Text('X', style: _style),
    _ => const Icon(Icons.check_circle, size: 20, color: EdoColors.greenText),
  };
}
