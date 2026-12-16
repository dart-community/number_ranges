import 'package:number_ranges/number_ranges.dart';
import 'package:test/test.dart';

void main() {
  group('NumberRange', () {
    test('rejects descending endpoints', () {
      expect(() => NumberRange.inclusive(4, 3), throwsArgumentError);
    });

    test('includes both endpoints and the integers between them', () {
      final range = NumberRange.inclusive(-3, 1);
      expect(range.min, -3);
      expect(range.max, 1);
      expect(range.contains(-4), isFalse);
      expect(range.contains(-3), isTrue);
      expect(range.contains(0), isTrue);
      expect(range.contains(1), isTrue);
      expect(range.contains(2), isFalse);
    });

    test('valueCount includes both endpoints', () {
      expect(NumberRange.inclusive(7, 7).valueCount, 1);
      expect(NumberRange.inclusive(-5, -2).valueCount, 4);
      expect(NumberRange.inclusive(-3, 1).valueCount, 5);
    });

    test('formats singletons and intervals that span zero', () {
      expect(NumberRange.inclusive(7, 7).toString(), '7');
      expect(NumberRange.inclusive(-3, 1).toString(), '-3-1');
    });

    test('format changes only the separator between distinct endpoints', () {
      final range = NumberRange.inclusive(-5, -2);
      expect(range.format(), '-5--2');
      expect(range.format(separator: .hyphen), '-5--2');
      expect(range.format(separator: .dots), '-5..-2');
      expect(range.toString(), '-5--2');
      expect(NumberRange.inclusive(-3, -3).format(separator: .dots), '-3');
    });

    test('normalizes negative zero on the web', () {
      // Negate at runtime so JavaScript can produce -0.
      final zero = -int.parse('0');
      final range = NumberRange.inclusive(zero, zero);
      expect(range.min.isNegative, isFalse);
      expect(range.max.isNegative, isFalse);
      expect(range.toString(), '0');
    });

    test('equality depends on both endpoints', () {
      final range = NumberRange.inclusive(-1, 7);
      final same = NumberRange.inclusive(-1, 7);
      expect(range, same);
      expect({range, same}, hasLength(1));
      expect(range, isNot(NumberRange.inclusive(-1, 6)));
      expect(range, isNot(NumberRange.inclusive(0, 7)));
    });
  });
}
