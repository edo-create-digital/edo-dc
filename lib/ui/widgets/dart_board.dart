import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../domain/board.dart';
import '../theme/tokens.dart';

/// The board to tap on. Reports where the finger landed, relative to the centre and in
/// board units (1 = outer edge of the double ring), so `BoardLayout.input.hitAt` can
/// score it. A tap on the ring with the numbers is outside the board: a miss.
class DartBoard extends StatelessWidget {
  const DartBoard({
    super.key,
    required this.onTap,
    this.marks = const [],
    this.highlight,
    this.enabled = true,
  });

  final ValueChanged<Offset> onTap;

  /// The darts of the running turn, in board units; null for a dart off the board.
  final List<Offset?> marks;

  /// A number to point out (the next target), 25 for the bull.
  final int? highlight;

  final bool enabled;

  /// Outer edge of the ring with the numbers, in board units.
  static const numberRing = 1.24;

  @override
  Widget build(BuildContext context) => Center(
    child: AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, c) {
          final unit = math.min(c.maxWidth, c.maxHeight) / 2 / numberRing;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: enabled
                ? (d) => onTap(
                    Offset(
                      (d.localPosition.dx - c.maxWidth / 2) / unit,
                      (d.localPosition.dy - c.maxHeight / 2) / unit,
                    ),
                  )
                : null,
            child: Semantics(
              label: 'Dartscheibe',
              child: CustomPaint(
                painter: BoardPainter(marks: List.of(marks), highlight: highlight),
                child: const SizedBox.expand(),
              ),
            ),
          );
        },
      ),
    ),
  );
}

/// Paints the board in the edo colours.
class BoardPainter extends CustomPainter {
  BoardPainter({this.marks = const [], this.highlight});

  final List<Offset?> marks;
  final int? highlight;

  static const _dark = EdoColors.text;
  static const _light = EdoColors.sand;
  static const _red = EdoColors.red;
  static const _green = EdoColors.green;
  static const _wire = Color(0xFFD9C7B5);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final unit = size.shortestSide / 2 / DartBoard.numberRing;
    const l = BoardLayout.input;
    const segment = math.pi / 10;

    canvas.drawCircle(center, unit * DartBoard.numberRing, Paint()..color = _dark);

    for (var i = 0; i < 20; i++) {
      // Canvas angles start at 3 o'clock; segment 0 (the 20) is centred at the top.
      final start = -math.pi / 2 - segment / 2 + i * segment;
      final even = i.isEven;
      _ring(canvas, center, unit * l.outerBull, unit * l.tripleInner, start, even ? _dark : _light);
      _ring(canvas, center, unit * l.tripleInner, unit * l.tripleOuter, start, even ? _red : _green);
      _ring(canvas, center, unit * l.tripleOuter, unit * l.doubleInner, start, even ? _dark : _light);
      _ring(canvas, center, unit * l.doubleInner, unit, start, even ? _red : _green);
    }
    canvas.drawCircle(center, unit * l.outerBull, Paint()..color = _green);
    canvas.drawCircle(center, unit * l.bull, Paint()..color = _red);

    // Wires: they also cover the hairlines between neighbouring fields.
    final wire = Paint()
      ..color = _wire
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, unit * 0.008);
    for (var i = 0; i < 20; i++) {
      final a = -math.pi / 2 - segment / 2 + i * segment;
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(center + dir * (unit * l.outerBull), center + dir * unit, wire);
    }
    for (final r in [l.bull, l.outerBull, l.tripleInner, l.tripleOuter, l.doubleInner, 1.0]) {
      canvas.drawCircle(center, unit * r, wire);
    }

    final numberRadius = unit * (1 + (DartBoard.numberRing - 1) / 2);
    for (var i = 0; i < 20; i++) {
      final number = boardNumbers[i];
      final a = i * segment;
      final pos = center + Offset(math.sin(a), -math.cos(a)) * numberRadius;
      final marked = highlight == number;
      if (marked) canvas.drawCircle(pos, unit * 0.105, Paint()..color = EdoColors.orange);
      final painter = TextPainter(
        text: TextSpan(
          text: '$number',
          style: TextStyle(
            color: marked ? Colors.white : _light,
            fontSize: unit * 0.13,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(canvas, pos - Offset(painter.width / 2, painter.height / 2));
      painter.dispose();
    }
    if (highlight == 25) {
      canvas.drawCircle(
        center,
        unit * (l.outerBull + 0.03),
        Paint()
          ..color = EdoColors.orange
          ..style = PaintingStyle.stroke
          ..strokeWidth = unit * 0.03,
      );
    }

    for (final m in marks) {
      if (m == null) continue;
      final pos = center + m * unit;
      canvas.drawCircle(pos, unit * 0.045, Paint()..color = Colors.white);
      canvas.drawCircle(
        pos,
        unit * 0.045,
        Paint()
          ..color = EdoColors.orange
          ..style = PaintingStyle.stroke
          ..strokeWidth = unit * 0.02,
      );
    }
  }

  /// One field: the part of the ring between [inner] and [outer] that belongs to the
  /// segment starting at [start].
  void _ring(Canvas canvas, Offset center, double inner, double outer, double start, Color color) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = outer - inner;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: (inner + outer) / 2),
      start,
      math.pi / 10,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(BoardPainter old) => true;
}
