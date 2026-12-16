import 'package:number_ranges/number_ranges.dart';
import 'package:test/test.dart';

void main() {
  const empty = NumberRanges.empty();

  group('NumberRanges', () {
    test('an empty selection contains no intervals or values', () {
      expect(NumberRanges.fromRanges([]), empty);
      expect(NumberRanges.fromValues([]), empty);
      expect(NumberRanges.tryParse('  '), empty);
      expect(empty.isEmpty, isTrue);
      expect(empty.isNotEmpty, isFalse);
      expect(empty.ranges, isEmpty);
      expect(empty.valueCount, 0);
      expect(empty.contains(0), isFalse);
      expect(empty.toString(), '');
      expect(empty.format(separator: .dots), '');
    });

    test('fromRanges copies its input before sorting and merging', () {
      final input = <NumberRange>[
        .inclusive(8, 8),
        .inclusive(1, 4),
        .inclusive(-3, -2),
        .inclusive(3, 7),
        .inclusive(5, 6),
      ];
      final original = [...input];
      final selection = NumberRanges.fromRanges(input);
      expect(input, original);

      input.clear();
      expect(selection.ranges, [
        NumberRange.inclusive(-3, -2),
        NumberRange.inclusive(1, 8),
      ]);
      expect(selection.isEmpty, isFalse);
      expect(selection.isNotEmpty, isTrue);
    });

    test('equality and hashing ignore input order and duplicates', () {
      final a = NumberRanges.parse('3, 5-8, 2, 3');
      final b = NumberRanges.parse('5-7,8,2-3');
      // expect(a, a) can short-circuit before calling operator ==.
      expect(a == a, isTrue);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect({a: 42}[b], 42);
    });

    test('the input separator does not affect equality or output', () {
      final a = NumberRanges.parse('-5--2,0,3-6');
      final b = NumberRanges.parse('-5..-2,0,3..6', separator: .dots);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      for (final selection in [a, b]) {
        expect(selection.format(separator: .dots), '-5..-2,0,3..6');
        expect(selection.format(separator: .hyphen), '-5--2,0,3-6');
        expect(selection.format(), '-5--2,0,3-6');
        expect(selection.toString(), '-5--2,0,3-6');
      }
    });

    test('a changed endpoint or a filled gap makes selections unequal', () {
      final selection = NumberRanges.parse('2-3,5-8');
      expect(selection, isNot(NumberRanges.parse('2-3,5-9')));
      expect(selection, isNot(NumberRanges.parse('2-8')));
    });

    test('contains finds singletons and both ends of each interval', () {
      final selection = NumberRanges.parse('-8--5,0,2-4,8');
      final candidates = [for (var i = -9; i <= 9; i++) i];
      final matches = candidates.where(selection.contains);
      expect(matches, [-8, -7, -6, -5, 0, 2, 3, 4, 8]);
    });

    test('valueCount counts each selected integer once', () {
      final selection = NumberRanges.parse('-2-1,0-3,8,8');
      expect(selection.valueCount, 7);
    });
  });

  group('NumberRanges.fromValues', () {
    test('groups sorted integers and ignores duplicates', () {
      final selection = NumberRanges.fromValues([-1, 0, 0, 1, 4, 5, 5, 8]);
      expect(selection.ranges, [
        NumberRange.inclusive(-1, 1),
        NumberRange.inclusive(4, 5),
        NumberRange.inclusive(8, 8),
      ]);
    });

    test('merges intervals when the last value fills a gap', () {
      final selection = NumberRanges.fromValues([1, 2, 4, 5, 3]);
      expect(selection.ranges, [NumberRange.inclusive(1, 5)]);
    });

    test('copies the input without reordering it', () {
      final input = [3, 1, 2];
      final selection = NumberRanges.fromValues(input);
      expect(input, [3, 1, 2]);

      input.clear();
      expect(selection.values, [1, 2, 3]);
    });

    test('reads a lazy iterable once', () {
      var iterations = 0;
      Iterable<int> values() sync* {
        iterations++;
        yield 7;
      }

      final selection = NumberRanges.fromValues(values());
      expect(selection.ranges, [NumberRange.inclusive(7, 7)]);
      expect(iterations, 1);
    });
  });

  group('NumberRanges.ranges', () {
    final a = NumberRanges.parse('1-4');
    final b = NumberRanges.fromRanges([.inclusive(3, 5)]);
    final replacement = NumberRange.inclusive(7, 7);
    for (final (origin, selection) in [
      ('fromRanges', b),
      ('fromValues', NumberRanges.fromValues([3, 4, 5])),
      ('parse', a),
      ('clip', a.clip(3, 4)),
      ('intersection', a.intersection(b)),
      ('union', a.union(b)),
      ('difference', a.difference(b)),
    ]) {
      test('is unmodifiable after $origin', () {
        final ranges = selection.ranges;
        expect(ranges.clear, throwsUnsupportedError);
        expect(() => ranges.add(replacement), throwsUnsupportedError);
        expect(() => ranges[0] = replacement, throwsUnsupportedError);
      });
    }
  });

  group('NumberRanges.values', () {
    test('skipping to or past the end gives an empty view', () {
      final values = NumberRanges.parse('0,2-3').values;
      for (final view in [empty.values, values.skip(3), values.skip(4)]) {
        expect(view, isEmpty);
        expect(view.length, 0);
        expect(view.contains(0), isFalse);
        expect(() => view.first, throwsStateError);
        expect(() => view.last, throwsStateError);
        expect(() => view.elementAt(0), throwsRangeError);
      }
    });

    test('reads the outer endpoints and excludes gaps from the count', () {
      final values = NumberRanges.parse('8-10,-4--2,0,-4').values;
      expect(values, isNotEmpty);
      expect(values.first, -4);
      expect(values.last, 10);
      expect(values.length, 7);
    });

    test('iterators over the same view advance independently', () {
      final values = NumberRanges.parse('1,3-4').values;
      final a = values.iterator;
      final b = values.iterator;

      expect(a.moveNext(), isTrue);
      expect(b.moveNext(), isTrue);
      expect(a.moveNext(), isTrue);
      expect(a.current, 3);
      expect(b.current, 1);

      expect(b.moveNext(), isTrue);
      expect(b.current, 3);
      expect(a.current, 3);
    });

    test('moveNext keeps returning false after exhaustion', () {
      final iterator = NumberRanges.parse('-2--1').values.iterator;
      expect(iterator.moveNext(), isTrue);
      expect(iterator.moveNext(), isTrue);
      expect(iterator.current, -1);
      expect(iterator.moveNext(), isFalse);
      expect(iterator.moveNext(), isFalse);
    });

    test('elementAt rejects indices outside the selection', () {
      final values = NumberRanges.parse('1-3,7').values;
      expect(() => values.elementAt(-1), throwsRangeError);
      expect(() => values.elementAt(values.length), throwsRangeError);
    });

    test('elementAt reports the index and length relative to the view', () {
      final tail = NumberRanges.parse('1-3,7').values.skip(2);
      expect(() => tail.elementAt(-1), throwsRangeError);
      expect(
        () => tail.elementAt(10),
        throwsA(
          isA<IndexError>()
              .having((e) => e.invalidValue, 'index', 10)
              .having((e) => e.length, 'length', 2),
        ),
      );
    });

    test('contains agrees with List<int>.contains', () {
      const selected = [-2, -1, 0, 3];
      final values = NumberRanges.fromValues(selected).values;
      for (final candidate in <Object?>[
        -2.0,
        -0.0,
        1,
        3.0,
        3.5,
        double.maxFinite,
        double.infinity,
        double.negativeInfinity,
        double.nan,
        '3',
        null,
      ]) {
        expect(
          values.contains(candidate),
          selected.contains(candidate),
          reason: 'contains($candidate)',
        );
      }
    });

    test('skip and take reject a negative count before iteration', () {
      expect(() => empty.values.skip(-1), throwsRangeError);
      expect(() => empty.values.take(-1), throwsRangeError);
      final tail = NumberRanges.parse('1-5').values.skip(2);
      expect(() => tail.skip(-1), throwsRangeError);
      expect(() => tail.take(-1), throwsRangeError);
    });

    test('skip and take count only selected integers across gaps', () {
      const selected = [-4, -3, -2, 0, 8, 9, 10];
      final values = NumberRanges.fromValues(selected).values;
      for (var count = 0; count <= selected.length + 1; count++) {
        expect(
          values.skip(count),
          selected.skip(count),
          reason: 'skip($count)',
        );
        expect(
          values.take(count),
          selected.take(count),
          reason: 'take($count)',
        );
      }
      expect(empty.values.skip(1), isEmpty);
      expect(empty.values.take(1), isEmpty);
    });

    test('chained skips count across gaps and stop inside an interval', () {
      final values = NumberRanges.parse('-4--2,5-7,10').values;
      final tail = values.skip(2).skip(2);
      expect(tail, [6, 7, 10]);
      expect(tail.length, 3);
      expect(tail.first, 6);
      expect(tail.last, 10);
      expect(tail.contains(5), isFalse);
      expect(tail.contains(6.0), isTrue);
      expect(tail.contains(8), isFalse);
      expect(tail.elementAt(0), 6);
      expect(tail.elementAt(2), 10);
    });

    test('restarts after partial iteration, including after skip', () {
      final values = NumberRanges.parse('3,0,2-4,-2-0,3').values;
      final tail = values.skip(1);
      expect(values.take(2), [-2, -1]);
      expect(tail.take(3), [-1, 0, 2]);
      expect(tail, [-1, 0, 2, 3, 4]);
      expect(values, [-2, -1, 0, 2, 3, 4]);
    });
  });

  group('NumberRanges.clip', () {
    final selection = NumberRanges.parse('1-3,5,7-9');

    test('trims only the outer intervals', () {
      expect(selection.clip(2, 8), NumberRanges.parse('2-3,5,7-8'));
      expect(selection.clip(0, 10), selection);
    });

    test('includes both bounds, even when they are equal', () {
      expect(selection.clip(3, 3).values, [3]);
      expect(selection.clip(3, 5).values, [3, 5]);
    });

    test('normalizes negative zero when trimming an interval', () {
      // Negate at runtime so JavaScript can produce -0.
      final zero = -int.parse('0');
      final range = NumberRanges.parse('-1-1').clip(zero, zero).ranges.single;
      expect(range.min.isNegative, isFalse);
      expect(range.max.isNegative, isFalse);
    });

    test('returns an empty selection when there is no overlap', () {
      expect(selection.clip(-1, 0), empty);
      expect(selection.clip(4, 4), empty);
      expect(selection.clip(10, 11), empty);
      expect(empty.clip(1, 9), empty);
    });

    test('returns an empty selection for inverted bounds', () {
      expect(selection.clip(1, 0), empty);
    });
  });

  group('NumberRanges set operations', () {
    final a = NumberRanges.parse('-5--1,3-5,8,11-14');
    final b = NumberRanges.parse('-2-3,6-7,9-12');

    test('intersection retains shared endpoints', () {
      expect(a.intersection(b), NumberRanges.parse('-2--1,3,11-12'));
      expect(a.intersection(NumberRanges.parse('6-7,15')), empty);
    });

    test('union joins adjacent intervals and preserves gaps', () {
      expect(a.union(b), NumberRanges.parse('-5-14'));
      final extended = a.union(NumberRanges.parse('-5--3,20'));
      expect(extended.ranges, [...a.ranges, NumberRange.inclusive(20, 20)]);
    });

    test('difference removes the right operand and leaves both intact', () {
      expect(a.difference(b), NumberRanges.parse('-5--3,4-5,8,13-14'));
      expect(b.difference(a), NumberRanges.parse('0-2,6-7,9-10'));
      expect(a.toString(), '-5--1,3-5,8,11-14');
      expect(b.toString(), '-2-3,6-7,9-12');
    });

    test('difference splits one interval around several exclusions', () {
      final full = NumberRanges.parse('1-20');
      final excluded = NumberRanges.parse('1,4-6,9,11-12,16-22');
      expect(full.difference(excluded), NumberRanges.parse('2-3,7-8,10,13-15'));
    });

    test('difference applies one exclusion across several intervals', () {
      final excluded = NumberRanges.parse('-2-12');
      expect(a.difference(excluded), NumberRanges.parse('-5--3,13-14'));
    });

    test('combining a selection with itself', () {
      expect(a.intersection(a), a);
      expect(a.union(a), a);
      expect(a.difference(a), empty);
    });

    test('combining with an empty selection in either order', () {
      expect(a.intersection(empty), empty);
      expect(empty.intersection(a), empty);
      expect(a.union(empty), a);
      expect(empty.union(a), a);
      expect(a.difference(empty), a);
      expect(empty.difference(a), empty);
    });
  });

  group('Large selections', () {
    const last = 1_000_000_000;
    final selection = NumberRanges.parse('1-$last');

    test('reads either end of a billion consecutive integers', () {
      expect(selection.ranges, [NumberRange.inclusive(1, last)]);
      expect(selection.valueCount, last);
      expect(selection.toString(), '1-$last');
      final values = selection.values;
      expect(values.first, 1);
      expect(values.last, last);
      expect(values.length, last);
      expect(values.take(3), [1, 2, 3]);
      expect(values.elementAt(last - 2), last - 1);
      expect(values.contains(last), isTrue);
      expect(values.contains(last + 1), isFalse);
      expect(selection.contains(last - 1), isTrue);
      expect(selection.contains(last + 1), isFalse);
      expect(selection.clip(last - 1, last + 2).values, [last - 1, last]);
    });

    test('skip preserves lookups near the end of a large interval', () {
      final tail = selection.values.skip(1);
      expect(tail.length, last - 1);
      expect(tail.last, last);
      expect(tail.contains(last), isTrue);
      expect(tail.elementAt(last - 2), last);
      expect(tail.skip(last - 2).single, last);
    });

    test('finds values near the end of a sparse selection', () {
      final sparse = NumberRanges.fromValues(
        Iterable.generate(10_000, (i) => 3 * i),
      );
      expect(sparse.ranges, hasLength(10_000));
      expect(sparse.contains(29_997), isTrue);
      expect(sparse.contains(29_996), isFalse);
      expect(sparse.clip(29_993, 30_000).values, [29_994, 29_997]);
    });
  });
}
