import 'package:edo_dc/domain/board.dart';
import 'package:edo_dc/domain/dart_hit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the centre is the bullseye, outside the double ring is a miss', () {
    const l = BoardLayout.real;
    expect(l.hitAt(0, 0), DartHit.bull);
    expect(l.hitAt(0.07, 0), DartHit.outerBull);
    expect(l.hitAt(0, -1.01), DartHit.miss);
  });

  test('20 at the top, 6 on the right, 3 at the bottom, 11 on the left', () {
    const l = BoardLayout.real;
    expect(l.hitAt(0, -0.8), const DartHit(20, 1));
    expect(l.hitAt(0.8, 0), const DartHit(6, 1));
    expect(l.hitAt(0, 0.8), const DartHit(3, 1));
    expect(l.hitAt(-0.8, 0), const DartHit(11, 1));
  });

  test('rings of a real board, measured in millimetres', () {
    const l = BoardLayout.real;
    expect(l.hitAt(0, -50 / 170), const DartHit(20, 1));
    expect(l.hitAt(0, -103 / 170), const DartHit(20, 3));
    expect(l.hitAt(0, -130 / 170), const DartHit(20, 1));
    expect(l.hitAt(0, -166 / 170), const DartHit(20, 2));
  });

  test('aiming at the middle of a field hits that field, on both boards', () {
    for (final layout in [BoardLayout.real, BoardLayout.input]) {
      for (var n = 1; n <= 20; n++) {
        for (var m = 1; m <= 3; m++) {
          final c = layout.centerOf(DartHit(n, m));
          expect(layout.hitAt(c.dx, c.dy), DartHit(n, m));
        }
      }
      for (final b in [DartHit.bull, DartHit.outerBull]) {
        final c = layout.centerOf(b);
        expect(layout.hitAt(c.dx, c.dy), b);
      }
    }
  });

  test('labels and the compact form for storage', () {
    expect(const DartHit(20, 3).label, 'T20');
    expect(const DartHit(16, 2).label, 'D16');
    expect(const DartHit(5, 1).label, '5');
    expect(DartHit.outerBull.label, '25');
    expect(DartHit.bull.label, 'Bull');
    expect(DartHit.bull.score, 50);
    for (final h in [const DartHit(20, 3), DartHit.bull, DartHit.miss, const DartHit(1, 1)]) {
      expect(DartHit.fromCode(h.code), h);
    }
  });
}
