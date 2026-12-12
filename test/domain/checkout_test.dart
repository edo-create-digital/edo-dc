import 'package:edo_dc/domain/checkout.dart';
import 'package:flutter_test/flutter_test.dart';

String route(int score, int darts, {bool doubleOut = true}) =>
    checkout(score, darts, doubleOut: doubleOut)?.map((h) => h.label).join(' ') ?? 'none';

void main() {
  test('the highest finishes', () {
    expect(route(170, 3), 'T20 T20 Bull');
    expect(route(167, 3), 'T20 T19 Bull');
    expect(route(160, 3), 'T20 T20 D20');
  });

  test('scores that cannot be finished', () {
    for (final score in [180, 169, 168, 166, 165, 163, 162, 159]) {
      expect(route(score, 3), 'none');
    }
    expect(route(1, 3), 'none');
    expect(route(3, 1), 'none');
    expect(route(120, 2), 'none');
  });

  test('well-known routes', () {
    expect(route(100, 3), 'T20 D20');
    expect(route(81, 3), 'T19 D12');
    expect(route(61, 3), '25 D18');
    expect(route(40, 3), 'D20');
    expect(route(32, 3), 'D16');
    expect(route(3, 3), '1 D1');
    expect(route(2, 3), 'D1');
  });

  test('fewer darts in hand change the route', () {
    expect(route(110, 3), 'T20 18 D16');
    expect(route(110, 2), 'T20 Bull');
    expect(route(50, 3), '18 D16');
    expect(route(50, 1), 'Bull');
  });

  test('every route adds up, ends on a double and fits the darts in hand', () {
    for (var score = 2; score <= 170; score++) {
      for (var darts = 1; darts <= 3; darts++) {
        final r = checkout(score, darts);
        if (r == null) continue;
        expect(r.fold<int>(0, (sum, h) => sum + h.score), score);
        expect(r.last.isDouble, isTrue);
        expect(r.length, lessThanOrEqualTo(darts));
      }
    }
  });

  test('straight out ends on any field', () {
    expect(route(180, 3, doubleOut: false), 'T20 T20 T20');
    expect(route(60, 1, doubleOut: false), 'T20');
    expect(route(1, 1, doubleOut: false), '1');
  });
}
