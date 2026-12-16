import 'dart:math';

import 'package:number_ranges/number_ranges.dart';
import 'package:test/test.dart';

void main() {
  for (final separator in RangeSeparator.values) {
    test('NumberRanges operations agree with Set<int> (${separator.name})', () {
      // Replay the same inputs for each separator, changing only its text.
      final random = Random(83019);
      for (var trial = 0; trial < 500; trial++) {
        final (sourceA, setA) = _randomInput(random, separator);
        final (sourceB, setB) = _randomInput(random, separator);
        final a = NumberRanges.parse(sourceA, separator: separator);
        final b = NumberRanges.parse(sourceB, separator: separator);
        final inputs = 'trial $trial, a = "$sourceA", b = "$sourceB"';

        _check(a, setA, 'parse(a), $inputs');
        _check(b, setB, 'parse(b), $inputs');
        for (var i = -25; i <= 25; i++) {
          expect(a.contains(i), setA.contains(i), reason: '$inputs, value $i');
        }

        final lower = random.nextInt(51) - 25;
        final upper = random.nextInt(51) - 25;
        _check(
          a.clip(lower, upper),
          setA.where((i) => lower <= i && i <= upper).toSet(),
          'clip($lower, $upper), $inputs',
        );

        final union = a.union(b);
        final overlap = a.intersection(b);
        final remainder = a.difference(b);
        _check(union, setA.union(setB), 'union, $inputs');
        _check(overlap, setA.intersection(setB), 'intersection, $inputs');
        _check(remainder, setA.difference(setB), 'difference, $inputs');

        expect(b.union(a), union, reason: inputs);
        expect(b.intersection(a), overlap, reason: inputs);

        // The overlap and remainder partition the first selection.
        expect(remainder.union(overlap), a, reason: inputs);
        expect(remainder.intersection(b), isEmpty, reason: inputs);
      }
    });
  }
}

// Generate small intervals so each can be expanded independently into a set.
(String, Set<int>) _randomInput(Random random, RangeSeparator separator) {
  final items = <String>[];
  final values = <int>{};
  final count = random.nextInt(12);
  for (var i = 0; i < count; i++) {
    final min = random.nextInt(41) - 20;
    final max = min + random.nextInt(6);
    // Sometimes spell a singleton as a range with equal endpoints.
    if (min == max && random.nextBool()) {
      items.add('$min');
    } else {
      final before = random.nextBool() ? ' ' : '';
      final after = random.nextBool() ? ' ' : '';
      items.add('$min$before${separator.text}$after$max');
    }
    if (random.nextInt(5) == 0) {
      items.add(items.last);
    }
    for (var n = min; n <= max; n++) {
      values.add(n);
    }
  }
  return (items.join(', '), values);
}

void _check(NumberRanges actual, Set<int> expected, String reason) {
  final sorted = expected.toList()..sort();
  final values = actual.values;
  expect(actual.valueCount, sorted.length, reason: reason);
  expect(values, sorted, reason: reason);
  expect(
    List.generate(sorted.length, values.elementAt),
    sorted,
    reason: reason,
  );
  expect(NumberRanges.fromValues(expected), actual, reason: reason);
  expect(NumberRanges.parse(actual.toString()), actual, reason: reason);
  final dotted = actual.format(separator: .dots);
  expect(NumberRanges.parse(dotted, separator: .dots), actual, reason: reason);

  // Every pair of consecutive intervals must leave a gap.
  final ranges = actual.ranges;
  for (var i = 1; i < ranges.length; i++) {
    expect(ranges[i].min, greaterThan(ranges[i - 1].max + 1), reason: reason);
  }
}
