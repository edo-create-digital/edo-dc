/// JSON object as `dart:convert` reads it.
typedef Json = Map<String, dynamic>;

/// One dart and where it landed.
///
/// [number] is 0 for a miss, 1–20 for a segment and 25 for the bull area.
/// [multiplier] is 0 for a miss, 1 for a single (or the outer bull), 2 for a double
/// (or the bullseye) and 3 for a triple.
class DartHit {
  const DartHit(this.number, this.multiplier);

  /// Reads the compact form written by [code].
  factory DartHit.fromCode(int code) => DartHit(code ~/ 10, code % 10);

  static const miss = DartHit(0, 0);
  static const outerBull = DartHit(25, 1);
  static const bull = DartHit(25, 2);

  final int number;
  final int multiplier;

  int get score => number * multiplier;
  bool get isMiss => multiplier == 0;
  bool get isDouble => multiplier == 2;

  /// Compact form for storage: T20 = 203, bullseye = 252, miss = 0.
  int get code => number * 10 + multiplier;

  /// Label the way darts players write it: T20, D16, 5, 25, Bull.
  String get label {
    if (isMiss) return '–';
    if (number == 25) return multiplier == 2 ? 'Bull' : '25';
    return switch (multiplier) {
      3 => 'T$number',
      2 => 'D$number',
      _ => '$number',
    };
  }

  @override
  bool operator ==(Object other) =>
      other is DartHit && other.number == number && other.multiplier == multiplier;

  @override
  int get hashCode => Object.hash(number, multiplier);

  @override
  String toString() => label;
}
