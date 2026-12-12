import 'dart:math' as math;

import 'dart_hit.dart';

/// Segment numbers clockwise, starting at the top.
const boardNumbers = [20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5];

/// Ring radii as a share of the outer edge of the double ring (= 1.0).
///
/// Coordinates are relative to the centre of the board, x to the right, y downwards
/// (screen coordinates), in the same unit.
class BoardLayout {
  const BoardLayout({
    required this.bull,
    required this.outerBull,
    required this.tripleInner,
    required this.tripleOuter,
    required this.doubleInner,
  });

  /// A real board (outer edge of the double ring at 170 mm). The bots throw at this one.
  static const real = BoardLayout(
    bull: 6.35 / 170,
    outerBull: 15.9 / 170,
    tripleInner: 99 / 170,
    tripleOuter: 107 / 170,
    doubleInner: 162 / 170,
  );

  /// The board for tapping: bull, triple ring and double ring are wider than on a real
  /// board, so a finger hits them.
  static const input = BoardLayout(
    bull: 0.085,
    outerBull: 0.19,
    tripleInner: 0.5,
    tripleOuter: 0.66,
    doubleInner: 0.82,
  );

  final double bull;
  final double outerBull;
  final double tripleInner;
  final double tripleOuter;
  final double doubleInner;

  /// What a dart at ([dx], [dy]) scores.
  DartHit hitAt(double dx, double dy) {
    final r = math.sqrt(dx * dx + dy * dy);
    if (r > 1) return DartHit.miss;
    if (r <= bull) return DartHit.bull;
    if (r <= outerBull) return DartHit.outerBull;
    // Angle from the top, clockwise, 0 … 2π.
    var angle = math.atan2(dx, -dy);
    if (angle < 0) angle += 2 * math.pi;
    final index = ((angle + math.pi / 20) / (math.pi / 10)).floor() % 20;
    final number = boardNumbers[index];
    if (r < tripleInner) return DartHit(number, 1);
    if (r < tripleOuter) return DartHit(number, 3);
    if (r < doubleInner) return DartHit(number, 1);
    return DartHit(number, 2);
  }

  /// The middle of the field for [hit]: where a player aims. Singles are aimed at the
  /// large outer single field.
  ({double dx, double dy}) centerOf(DartHit hit) {
    if (hit.isMiss || hit.number == 25) {
      if (hit.number == 25 && hit.multiplier == 1) return (dx: 0.0, dy: -(bull + outerBull) / 2);
      return (dx: 0.0, dy: 0.0);
    }
    final angle = boardNumbers.indexOf(hit.number) * math.pi / 10;
    final r = switch (hit.multiplier) {
      3 => (tripleInner + tripleOuter) / 2,
      2 => (doubleInner + 1) / 2,
      _ => (tripleOuter + doubleInner) / 2,
    };
    return (dx: r * math.sin(angle), dy: -r * math.cos(angle));
  }
}
