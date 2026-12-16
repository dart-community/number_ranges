import 'dart:convert';

import 'package:number_ranges/number_ranges.dart';
import 'package:test/test.dart';

void main() {
  group('NumberRanges.parse and tryParse', () {
    const cases = {
      '': '',
      ' \t\n\r\f\v ': '',
      '42': '42',
      '000003': '3',
      '-0,000,-000': '0',
      '-007--007': '-7',
      '2-2': '2',
      '3,2': '2-3',
      '1, 3-6, 5-8, 11': '1,3-8,11',
      '11,5-8,3-6,1,6,3-6': '1,3-8,11',
      '7,1-3,9-10,4-6,8': '1-10',
      '2-5,2-8,3-4,8-10,10-10': '2-10',
      '-5--2': '-5--2',
      '-2-3': '-2-3',
      '-2--0': '-2-0',
      '0,-1,-2,-3--2,2': '-3-0,2',
      '-1,-10,-8--5,-4': '-10,-8--4,-1',
      '\t -5  -\n-3,\r\n 0\f-\v2 , 12\t': '-5--3,0-2,12',
      '009, 00012 - 0015, -0008': '-8,9,12-15',
    };

    for (final MapEntry(key: source, value: expected) in cases.entries) {
      test('formats ${jsonEncode(source)} as "$expected"', () {
        final selection = NumberRanges.parse(source);
        final formatted = selection.toString();
        expect(formatted, expected);
        expect(NumberRanges.tryParse(source), selection);
        expect(NumberRanges.parse(formatted), selection);
      });
    }

    test('a long prefix of zeros preserves the decimal value', () {
      final zeros = '0' * 10_000;
      final selection = NumberRanges.parse('-${zeros}2-${zeros}3');
      expect(selection.ranges, [NumberRange.inclusive(-2, 3)]);
    });
  });

  group('Range separators', () {
    test('text gives the literal separator between endpoints', () {
      expect(RangeSeparator.hyphen.text, '-');
      expect(RangeSeparator.dots.text, '..');
    });

    test('hyphens are the default and dots require an explicit choice', () {
      final selection = NumberRanges.parse('-5--2');
      expect(NumberRanges.parse('-5--2', separator: .hyphen), selection);
      expect(() => NumberRanges.parse('-5..-2'), throwsFormatException);
      expect(NumberRanges.tryParse('-5..-2'), isNull);
      expect(NumberRanges.tryParse('-5..-2', separator: .dots), selection);
    });

    test('dots allow signed endpoints, whitespace and normalization', () {
      const source = ' 5 .. 7, -005\t..\n-3, -2..-0, 1..2, 9..9 ';
      final selection = NumberRanges.parse(source, separator: .dots);
      expect(selection.values, [-5, -4, -3, -2, -1, 0, 1, 2, 5, 6, 7, 9]);
      expect(selection.format(separator: .dots), '-5..2,5..7,9');
      expect(NumberRanges.tryParse(source, separator: .dots), selection);
      expect(NumberRanges.tryParse('  ', separator: .dots), isEmpty);
    });

    _rejects('1-3,5..7', 5, 'Expected a comma or a hyphen (-).');
    _rejectEach('Expected a comma or two dots (..).', {
      '1-3': 1,
      '-5--2': 2,
      '-5 -2': 3,
      '1..3,5-7': 6,
      '1‥3': 1, // Two dot leader (U+2025).
      '1…3': 1, // Horizontal ellipsis (U+2026).
    }, separator: .dots);
    _rejectEach('Expected a second dot immediately after the first.', {
      '1.': 2,
      '1.,2': 2,
      '1.3': 2,
      '1. .3': 2,
    }, separator: .dots);
    _rejectEach('Expected an integer after the range separator.', {
      '1..': 3,
      '1..,2': 3,
      '1..  ,2': 5,
    }, separator: .dots);
    _rejectEach(contains('Expected an integer after the range separator.'), {
      '1...3': 3,
      '1..=3': 3,
      '1..<3': 3,
    }, separator: .dots);
    _rejects('..3', 0, contains('Expected an integer.'), separator: .dots);
    _rejects(
      '1..-',
      4,
      'Expected a digit (0-9) immediately after the minus sign.',
      separator: .dots,
    );
    _rejectEach(contains('Use -5..-2 instead.'), {
      '-2..-5': 4,
      ' -2 ..\t-5 , 9': 7,
    }, separator: .dots);
    _rejectEach('Expected a comma between items.', {
      '8..3.5': 4,
      '1..3..5': 4,
      '1..3-5': 4,
    }, separator: .dots);
    _rejects(
      '1..4503599627370496',
      18,
      contains('Integer out of range.'),
      separator: .dots,
    );
  });

  group('Missing integers', () {
    _rejectEach('Expected an integer.', {',': 0, ',1': 0});
    _rejectEach('Expected an integer after the comma.', {
      '1,,3': 2,
      '1,  ,3': 4,
      '1,': 2,
      '1, \n': 4,
    });
    _rejectEach('Expected an integer after the range separator.', {
      '1-': 2,
      '1-   ': 5,
      '1-,2': 2,
    });
  });

  group('Invalid integers', () {
    const hint = 'Use digits 0-9 with an optional leading minus sign (-).';
    _rejectEach('Expected an integer. $hint', {
      '+1': 0,
      '−3': 0, // Unicode minus sign.
      '١': 0, // Arabic-Indic digit.
    });
    _rejectEach('Expected an integer after the comma. $hint', {
      '1,abc,3': 2,
      '1, 🍎, 2': 3,
      '1,\u00a02': 2, // Non-breaking space.
    });
    _rejectEach('Expected an integer after the range separator. $hint', {
      '1- +2': 3,
      '1-−2': 2,
    });
    _rejectEach('Expected a digit (0-9) immediately after the minus sign.', {
      '-': 1,
      '--2': 1,
      '- 2': 1,
      '-١': 1,
      '1---2': 3,
      '-2 - - 1': 6,
    });
  });

  group('Descending ranges suggest the corrected order', () {
    _rejects('8-3', 2, contains('3-8'));
    _rejects('8-3 , 9', 2, contains('3-8'));
    _rejects('1--2', 2, contains('-2-1'));
    _rejects('-2--3', 3, contains('-3--2'));
    _rejects(' 1, \n 9 -  2', 11, contains('2-9'));
  });

  group('Invalid range syntax takes precedence over endpoint order', () {
    _rejectEach('Expected a comma between items.', {
      '8-3.5': 3,
      '8-3e1': 3,
      '12-1_000': 4,
      '4-3-2': 3,
      '1, 8 - 3  x': 10,
    });
  });

  group('Unsupported numbers and separators', () {
    _rejectEach('Expected a comma or a hyphen (-).', {
      '1 2': 2,
      '1\n2': 2,
      '1..3': 1,
      '3.14': 1,
      '1e3': 1,
      '0xFF': 1,
      '1_000': 1,
      '1;2': 1,
      '1–3': 1, // En dash.
      '1, -3 – -1': 6,
      '1\u0000': 1,
    });
    _rejectEach('Expected a comma between items.', {
      '1-2-3': 3,
      '1-3–5': 3,
      '1-1 3': 4,
    });
  });

  group('Overflow points to the first out-of-range digit', () {
    _rejectEach(contains('-4503599627370495 to 4503599627370495'), {
      '4503599627370496': 15,
      '-4503599627370496': 16,
      '1-4503599627370497': 17,
      '00045035996273704950': 19,
      '99999999999999999999999999999': 15,
    });
  });
}

void _rejectEach(
  Object message,
  Map<String, int> offsets, {
  RangeSeparator separator = .hyphen,
}) {
  for (final entry in offsets.entries) {
    _rejects(entry.key, entry.value, message, separator: separator);
  }
}

// Both entry points reject the same input. Only parse reports diagnostics.
void _rejects(
  String source,
  int offset,
  Object message, {
  RangeSeparator separator = .hyphen,
}) {
  final description = 'rejects ${jsonEncode(source)} at offset $offset';
  test('$description (separator: .${separator.name})', () {
    expect(
      () => NumberRanges.parse(source, separator: separator),
      throwsA(
        isA<FormatException>()
            .having((e) => e.source, 'source', source)
            .having((e) => e.offset, 'offset', offset)
            .having((e) => e.message, 'message', message),
      ),
    );
    expect(NumberRanges.tryParse(source, separator: separator), isNull);
  });
}
