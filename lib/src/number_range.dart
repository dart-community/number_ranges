/// @docImport 'number_ranges.dart';
library;

import 'range_separator.dart';

/// A nonempty, immutable interval of integers from [min] through [max].
///
/// Both endpoints are included,
/// and equal endpoints represent a single integer.
/// Use [NumberRanges.fromRanges] to combine multiple intervals,
/// or [NumberRanges.empty] to represent an empty selection.
final class NumberRange {
  // Limiting endpoints to ±(2⁵² − 1) caps the full span at 2⁵³ − 1 integers,
  // so `valueCount` stays exact when compiled to JavaScript.

  /// The smallest allowed endpoint, −(2⁵² − 1) (`-4503599627370495`).
  ///
  /// See [maxEndpoint] for the upper bound.
  static const int minEndpoint = -maxEndpoint;

  /// The largest allowed endpoint, 2⁵² − 1 (`4503599627370495`).
  ///
  /// See [minEndpoint] for the lower bound.
  static const int maxEndpoint = 0xF_FFFF_FFFF_FFFF;

  /// Creates an inclusive interval from [min] through [max].
  ///
  /// Pass equal values for [min] and [max] to represent a single integer.
  ///
  /// Throws a [RangeError] if [min] or [max] lies outside
  /// [minEndpoint] through [maxEndpoint].
  /// Throws an [ArgumentError] if [max] is less than [min].
  NumberRange.inclusive(int min, int max)
    : min = _checkedBound(min, 'min'),
      max = _checkedBound(max, 'max') {
    if (max < min) {
      throw ArgumentError.value(max, 'max', 'Must be at least $min.');
    }
  }

  /// The smallest integer in this interval.
  final int min;

  /// The largest integer in this interval.
  final int max;

  /// The number of integers from [min] through [max], inclusive.
  int get valueCount => max - min + 1;

  /// Whether [value] lies between [min] and [max], inclusive.
  bool contains(int value) => min <= value && value <= max;

  @override
  bool operator ==(Object other) =>
      other is NumberRange && min == other.min && max == other.max;

  @override
  int get hashCode => Object.hash(min, max);

  /// Formats this interval as a string using [separator].
  ///
  /// Equal endpoints format as a single integer without a separator.
  /// Otherwise, [RangeSeparator.text] separates [min] and [max].
  ///
  /// ```dart
  /// final range = NumberRange.inclusive(-5, -2);
  /// print(range.format()); // -5--2
  /// print(range.format(separator: .dots)); // -5..-2
  /// print(NumberRange.inclusive(3, 3).format(separator: .dots)); // 3
  /// ```
  String format({RangeSeparator separator = .hyphen}) =>
      min == max ? '$min' : '$min${separator.text}$max';

  /// Formats this interval with [RangeSeparator.hyphen], as in `3-8` or `7`.
  ///
  /// Use [format] to choose a different [RangeSeparator].
  @override
  String toString() => format();

  /// The validated endpoint [value], with `-0` normalized to `0` on the web.
  ///
  /// Throws a [RangeError] naming [name] if
  /// [value] lies outside [minEndpoint] through [maxEndpoint].
  static int _checkedBound(int value, String name) {
    RangeError.checkValueInInterval(value, minEndpoint, maxEndpoint, name);
    // On the web, -0 can be an int. Normalize it so it formats as 0.
    return value == 0 ? 0 : value;
  }
}
