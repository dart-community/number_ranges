import 'package:number_ranges/number_ranges.dart';
import 'package:test/test.dart';

const int _min = NumberRange.minEndpoint;
const int _max = NumberRange.maxEndpoint;

void main() {
  group('Endpoint limits', () {
    const belowMin = _min - 1;
    const aboveMax = _max + 1;
    final range = NumberRange.inclusive(_min, _max);
    final full = NumberRanges.fromRanges([range]);
    final edges = NumberRanges.fromRanges([
      .inclusive(_min, _min),
      .inclusive(_max, _max),
    ]);

    test('public constants match the documented limits', () {
      expect(_min, -4_503_599_627_370_495);
      expect(_max, 4_503_599_627_370_495);
    });

    test('NumberRange.inclusive accepts only endpoints within the limits', () {
      expect(range.contains(_min), isTrue);
      expect(range.contains(_max), isTrue);
      expect(() => NumberRange.inclusive(belowMin, 0), throwsRangeError);
      expect(() => NumberRange.inclusive(0, aboveMax), throwsRangeError);
    });

    test('fromValues accepts both limits', () {
      expect(NumberRanges.fromValues([_max, _min, _max]), edges);
    });

    for (final (values, invalid) in [
      ([aboveMax], aboveMax),
      ([_min, belowMin, 0], belowMin),
      ([0, aboveMax, _max], aboveMax),
    ]) {
      test('fromValues identifies the invalid integer in $values', () {
        expect(
          () => NumberRanges.fromValues(values),
          throwsA(
            isA<RangeError>()
                .having((e) => e.name, 'name', 'values')
                .having((e) => e.invalidValue, 'invalidValue', invalid),
          ),
        );
      });
    }

    test('parsing and formatting preserve both limits', () {
      for (final (source, selection) in [
        ('$_min-$_max', full),
        ('$_min,$_max', edges),
      ]) {
        expect(NumberRanges.parse(source), selection);
        expect(NumberRanges.tryParse(source), selection);
        expect(selection.toString(), source);
      }
    });

    test('two dots preserve both limits without expanding the range', () {
      const source = '$_min..$_max';
      expect(NumberRanges.parse(source, separator: .dots), full);
      expect(full.format(separator: .dots), source);
    });

    test('valueCount is exact for the full range', () {
      const count = 9_007_199_254_740_991;
      expect(range.valueCount, count);
      expect(full.valueCount, count);
    });

    test('valueCount is exact across two intervals spanning both limits', () {
      final withoutZero = NumberRanges.parse('$_min--1,1-$_max');
      expect(withoutZero.valueCount, 2 * _max);
    });

    test('elementAt is exact across the full range', () {
      final values = full.values;
      expect(values.elementAt(0), _min);
      expect(values.elementAt(_max), 0);
      expect(values.elementAt(values.length - 1), _max);
    });

    test('skip handles offsets across the full range', () {
      final values = full.values;
      final nonnegative = values.skip(_max);
      expect(nonnegative.take(3), [0, 1, 2]);
      expect(nonnegative.length, _max + 1);
      expect(nonnegative.elementAt(_max), _max);
      final last = nonnegative.skip(_max);
      expect(last.single, _max);
      expect(last.skip(1), isEmpty);
      expect(values.skip(values.length), isEmpty);
    });

    test('take preserves indexed lookups across the full range', () {
      final prefix = full.values.take(_max + 1);
      expect(prefix.length, _max + 1);
      expect(prefix.last, 0);
      expect(prefix.elementAt(_max - 1), -1);
      expect(prefix.skip(_max).single, 0);
      expect(full.values.skip(_max).take(2), [0, 1]);
    });

    test('oversized skips cannot wrap around to the start', () {
      // Four of these add up to 2⁶⁴, which wraps to 0 in 64-bit arithmetic.
      const count = 0x4000_0000_0000_0000;
      for (final view in [full.values, full.values.take(2)]) {
        final tail = view.skip(count).skip(count).skip(count).skip(count);
        // Passing the view to expect would print every integer on failure.
        expect(tail.isEmpty, isTrue);
        expect(tail.length, 0);
      }
    });

    test('contains returns false outside the limits', () {
      expect(full.contains(belowMin), isFalse);
      expect(full.contains(aboveMax), isFalse);
    });

    test('clip accepts bounds beyond either or both limits', () {
      expect(full.clip(belowMin, 0).ranges, [NumberRange.inclusive(_min, 0)]);
      expect(full.clip(0, aboveMax).ranges, [NumberRange.inclusive(0, _max)]);
      expect(full.clip(belowMin, aboveMax), full);
    });

    test('clip returns empty when the bounds exclude all values', () {
      const empty = NumberRanges.empty();
      expect(full.clip(belowMin, belowMin), empty);
      expect(full.clip(aboveMax, aboveMax), empty);
      expect(full.clip(aboveMax, belowMin), empty);
    });

    test('iteration visits consecutive integers near both limits', () {
      expect(full.values.take(2), [_min, _min + 1]);
      expect(full.clip(_max - 2, _max).values, [_max - 2, _max - 1, _max]);
    });

    test('set operations preserve the endpoints and their neighbors', () {
      final middle = full.difference(edges);
      expect(middle.ranges, [NumberRange.inclusive(_min + 1, _max - 1)]);
      expect(full.difference(middle), edges);
      expect(middle.union(edges), full);
      for (final subset in [edges, middle]) {
        expect(full.intersection(subset), subset);
        expect(full.union(subset), full);
      }
    });
  });
}
