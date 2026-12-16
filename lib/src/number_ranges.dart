import 'dart:math' as math show max, min;

import 'number_range.dart';
import 'parser.dart';
import 'range_separator.dart';

/// An immutable selection of integers stored as sorted inclusive intervals.
///
/// Duplicate values are ignored,
/// and overlapping or adjacent intervals merge into a single [NumberRange],
/// giving every selection a unique canonical form:
///
/// - Parse comma-separated text with [NumberRanges.parse] or [tryParse].
/// - Build from integers with [NumberRanges.fromValues],
///   from intervals with [NumberRanges.fromRanges],
///   or create an empty selection with [NumberRanges.empty].
///
/// Inspect a selection with [ranges], [values], [valueCount], and [contains].
/// Restrict or combine selections with
/// [clip], [union], [intersection], and [difference],
/// and format back to text with [format] or [toString].
final class NumberRanges {
  /// Creates a selection from [ranges] in any order.
  ///
  /// Sorts the intervals and merges any that overlap or are adjacent.
  /// Copies elements from [ranges] without modifying it,
  /// so later changes to the input collection don't affect this selection.
  ///
  /// ```dart
  /// final pages = NumberRanges.fromRanges([
  ///   .inclusive(4, 6),
  ///   .inclusive(1, 3),
  /// ]);
  /// print(pages); // 1-6
  /// ```
  factory NumberRanges.fromRanges(Iterable<NumberRange> ranges) =>
      NumberRanges._normalize(ranges.toList(growable: false));

  /// Creates a selection from the integers in [values] in any order.
  ///
  /// Reads [values] once without modifying it, ignores duplicates,
  /// and groups consecutive integers into [NumberRange] intervals.
  ///
  /// ```dart
  /// final pages = NumberRanges.fromValues([5, 2, 1, 3, 2]);
  /// print(pages); // 1-3,5
  /// ```
  ///
  /// Throws a [RangeError] if any integer in [values] lies outside
  /// [NumberRange.minEndpoint] through [NumberRange.maxEndpoint].
  factory NumberRanges.fromValues(Iterable<int> values) {
    final sorted = values.toList(growable: false);
    if (sorted.isEmpty) {
      return const NumberRanges.empty();
    }

    // Only sort if a value is out of order.
    for (var i = 1; i < sorted.length; i++) {
      if (sorted[i] < sorted[i - 1]) {
        sorted.sort((a, b) => a.compareTo(b));
        break;
      }
    }

    // Check both extremes here so range errors name the `values` argument.
    const lower = NumberRange.minEndpoint;
    const upper = NumberRange.maxEndpoint;
    final first = sorted.first;
    RangeError.checkValueInInterval(first, lower, upper, 'values');
    RangeError.checkValueInInterval(sorted.last, lower, upper, 'values');

    final result = <NumberRange>[];
    var min = first;
    var max = first;
    for (var i = 1; i < sorted.length; i++) {
      final value = sorted[i];
      if (value > max + 1) {
        result.add(.inclusive(min, max));
        min = value;
      }
      max = value;
    }
    result.add(.inclusive(min, max));
    return NumberRanges._fromNormalized(result);
  }

  /// Creates a selection containing no integers.
  const NumberRanges.empty() : ranges = const [];

  /// Parses comma-separated integers and inclusive ranges from [source].
  ///
  /// Each item in [source] is either a single integer or
  /// two endpoints separated by [separator],
  /// which defaults to [RangeSeparator.hyphen].
  /// Ranges include both endpoints,
  /// and parsed intervals are sorted and merged.
  /// Empty input or input containing only ASCII whitespace
  /// produces an empty selection.
  ///
  /// Integers use ASCII digits (`0` through `9`)
  /// with an optional `-` immediately before the first digit.
  /// Leading zeros are allowed, and `-0` normalizes to `0`.
  /// ASCII whitespace can surround items and range separators,
  /// though not between the two dots of [RangeSeparator.dots].
  ///
  /// ```dart
  /// final pages = NumberRanges.parse('8, 3-6, 1, 5-7, 3');
  /// print(pages); // 1,3-8
  ///
  /// final offsets = NumberRanges.parse('-5..-2, 0', separator: .dots);
  /// print(offsets.format(separator: .dots)); // -5..-2,0
  /// ```
  ///
  /// Throws a [FormatException] if [source] contains malformed syntax,
  /// a range using another separator,
  /// a descending range (`max < min`),
  /// or an integer outside
  /// [NumberRange.minEndpoint] through [NumberRange.maxEndpoint].
  /// The exception sets [FormatException.source] to [source]
  /// and [FormatException.offset] to the zero-based UTF-16 failure index,
  /// or `source.length` if [source] ends prematurely.
  ///
  /// Use [tryParse] to return `null` instead of throwing on invalid input.
  factory NumberRanges.parse(
    String source, {
    RangeSeparator separator = .hyphen,
  }) => NumberRanges._normalize(parseRanges(source, separator));

  /// Parses [source] like [NumberRanges.parse], returning `null` on failure.
  ///
  /// Every range must use [separator],
  /// which defaults to [RangeSeparator.hyphen].
  /// Returns an empty selection if [source] is
  /// empty or contains only ASCII whitespace.
  static NumberRanges? tryParse(
    String source, {
    RangeSeparator separator = .hyphen,
  }) {
    try {
      return NumberRanges.parse(source, separator: separator);
    } on FormatException {
      return null;
    }
  }

  /// Creates a canonical selection by sorting and merging [input].
  ///
  /// If the intervals are out of order, [input] must be safe to sort in place.
  /// Merges overlapping and adjacent intervals with [_append].
  factory NumberRanges._normalize(List<NumberRange> input) {
    if (input.isEmpty) {
      return const NumberRanges.empty();
    }

    // Only sort if an interval is out of order.
    for (var i = 1; i < input.length; i++) {
      if (input[i].min < input[i - 1].min) {
        input.sort((a, b) => a.min.compareTo(b.min));
        break;
      }
    }

    final result = <NumberRange>[];
    for (final range in input) {
      _append(result, range);
    }
    return NumberRanges._fromNormalized(result);
  }

  /// Creates a selection backed by an unmodifiable copy of [input].
  ///
  /// Callers must supply [input] in canonical form:
  /// sorted by [NumberRange.min] with at least one unselected integer
  /// between consecutive intervals.
  NumberRanges._fromNormalized(List<NumberRange> input)
    : ranges = input.isEmpty ? const [] : List.unmodifiable(input);

  /// The unmodifiable, ascending intervals in this selection.
  ///
  /// Consecutive intervals always leave a gap of at least
  /// one unselected integer (`ranges[i - 1].max + 1 < ranges[i].min`).
  /// Use [valueCount] to count the selected integers across all intervals.
  final List<NumberRange> ranges;

  /// Whether this selection contains no integers.
  bool get isEmpty => ranges.isEmpty;

  /// Whether this selection contains at least one integer.
  bool get isNotEmpty => ranges.isNotEmpty;

  /// The number of distinct integers in this selection.
  ///
  /// Sums [NumberRange.valueCount] across [ranges]
  /// without iterating over individual integers.
  ///
  /// ```dart
  /// final pages = NumberRanges.parse('1-3,5');
  /// print(pages.ranges.length); // 2
  /// print(pages.valueCount); // 4
  /// ```
  int get valueCount {
    var count = 0;
    for (final range in ranges) {
      count += range.valueCount;
    }
    return count;
  }

  /// The distinct integers in this selection, in ascending order.
  ///
  /// Iteration is lazy.
  /// [Iterable.skip] and [Iterable.take] work on intervals
  /// without visiting individual integers, even when chained.
  /// Use [clip] to restrict this selection by value.
  ///
  /// ```dart
  /// final values = NumberRanges.parse('7-10,2-3,3').values;
  /// print(values.elementAt(2)); // 7
  /// print(values.skip(1).take(3)); // (3, 7, 8)
  /// ```
  ///
  /// When you know the position exists,
  /// prefer [Iterable.last] and [Iterable.elementAt].
  /// [IterableExtensions.lastOrNull] and [IterableExtensions.elementAtOrNull]
  /// can scan this entire selection.
  Iterable<int> get values => _Values._(this);

  /// Whether this selection contains [value].
  bool contains(int value) {
    final candidateIndex = _firstWithMaxAtLeast(value);
    return candidateIndex < ranges.length &&
        ranges[candidateIndex].min <= value;
  }

  /// The first index in [ranges] where [NumberRange.max] is at least [value],
  /// or `ranges.length` if every interval ends before [value].
  int _firstWithMaxAtLeast(int value) {
    var low = 0;
    var high = ranges.length;

    while (low < high) {
      final mid = low + (high - low) ~/ 2;
      if (ranges[mid].max < value) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }

    return low;
  }

  /// The integers in this selection from [min] through [max], inclusive.
  ///
  /// Either bound can be any [int], including values
  /// below [NumberRange.minEndpoint] or above [NumberRange.maxEndpoint].
  /// Empty if [min] exceeds [max],
  /// so `pages.clip(1, pageCount)` works even when `pageCount` is `0`.
  NumberRanges clip(int min, int max) {
    if (min > max || isEmpty) {
      return const NumberRanges.empty();
    }

    if (min <= ranges.first.min && ranges.last.max <= max) {
      return this;
    }

    final result = <NumberRange>[];
    for (var i = _firstWithMaxAtLeast(min); i < ranges.length; i++) {
      final range = ranges[i];
      if (range.min > max) {
        break;
      }

      if (min <= range.min && range.max <= max) {
        result.add(range);
      } else {
        result.add(
          .inclusive(math.max(range.min, min), math.min(range.max, max)),
        );
      }
    }
    return NumberRanges._fromNormalized(result);
  }

  /// The integers common to this selection and [other].
  ///
  /// Shared endpoints are included.
  /// For example, `1-4` and `4-7` intersect at `4`.
  NumberRanges intersection(NumberRanges other) {
    if (isEmpty || other.isEmpty) {
      return const NumberRanges.empty();
    }

    final result = <NumberRange>[];
    var i = 0;
    var j = 0;
    while (i < ranges.length && j < other.ranges.length) {
      final a = ranges[i];
      final b = other.ranges[j];
      final min = math.max(a.min, b.min);
      final max = math.min(a.max, b.max);
      if (min <= max) result.add(.inclusive(min, max));
      if (a.max <= b.max) i++;
      if (b.max <= a.max) j++;
    }
    return NumberRanges._fromNormalized(result);
  }

  /// The integers in this selection, [other], or both.
  ///
  /// Overlapping and adjacent intervals merge,
  /// so the union of `1-3` and `4-6` is `1-6`.
  NumberRanges union(NumberRanges other) {
    if (other.isEmpty) return this;
    if (isEmpty) return other;

    final result = <NumberRange>[];
    var i = 0;
    var j = 0;
    while (i < ranges.length || j < other.ranges.length) {
      if (j == other.ranges.length ||
          (i < ranges.length && ranges[i].min <= other.ranges[j].min)) {
        _append(result, ranges[i++]);
      } else {
        _append(result, other.ranges[j++]);
      }
    }
    return NumberRanges._fromNormalized(result);
  }

  /// Appends [next] to [result],
  /// merging with `result.last` when they overlap or are adjacent.
  ///
  /// Callers must supply intervals in
  /// non-decreasing order of [NumberRange.min].
  static void _append(List<NumberRange> result, NumberRange next) {
    if (result.isEmpty || next.min > result.last.max + 1) {
      result.add(next);
    } else if (next.max > result.last.max) {
      result.last = .inclusive(result.last.min, next.max);
    }
  }

  /// The integers in this selection that are absent from [other].
  ///
  /// Removing values from the middle of an interval splits it.
  /// For example, subtracting `3-5` from `1-8` leaves `1-2,6-8`.
  NumberRanges difference(NumberRanges other) {
    if (isEmpty || other.isEmpty) {
      return this;
    }

    final result = <NumberRange>[];
    var j = 0;
    intervals:
    for (final range in ranges) {
      var min = range.min;
      while (j < other.ranges.length && other.ranges[j].max < min) {
        j++;
      }
      while (j < other.ranges.length && other.ranges[j].min <= range.max) {
        final cut = other.ranges[j];
        if (min < cut.min) {
          result.add(.inclusive(min, cut.min - 1));
        }
        // The same cut might also cover the beginning of the next interval.
        if (cut.max >= range.max) continue intervals;
        min = cut.max + 1;
        j++;
      }
      result.add(min == range.min ? range : .inclusive(min, range.max));
    }
    return NumberRanges._fromNormalized(result);
  }

  /// Whether [other] is a [NumberRanges] with the same integers.
  ///
  /// Because [ranges] is stored in canonical form,
  /// input order, duplicates, original grouping, and [RangeSeparator] choice
  /// don't affect equality.
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! NumberRanges || ranges.length != other.ranges.length) {
      return false;
    }
    for (var i = 0; i < ranges.length; i++) {
      if (ranges[i] != other.ranges[i]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(ranges);

  /// Formats this selection as comma-separated integers and inclusive ranges.
  ///
  /// Formats each interval in [ranges] using
  /// [separator] through [NumberRange.format],
  /// regardless of how this selection was built.
  /// An empty selection formats as `''`.
  /// Passing the result to [NumberRanges.parse] with the same [separator]
  /// produces an equal selection.
  ///
  /// ```dart
  /// final offsets = NumberRanges.parse('-5..-2, 0', separator: .dots);
  /// print(offsets.format()); // -5--2,0
  /// print(offsets.format(separator: .dots)); // -5..-2,0
  /// ```
  String format({RangeSeparator separator = .hyphen}) =>
      ranges.map((range) => range.format(separator: separator)).join(',');

  /// Formats this selection with [RangeSeparator.hyphen], as in `1,3-8,11`.
  ///
  /// Passing the result to [NumberRanges.parse] with
  /// its default separator produces an equal selection.
  /// Use [format] to choose a different [RangeSeparator].
  @override
  String toString() => format();
}

/// A lazy view of the integers in a [NumberRanges] selection.
///
/// Uses the intervals in [_selection] for membership and index lookups.
final class _Values extends Iterable<int> {
  /// Creates an ascending view of the integers in [_selection].
  const _Values._(this._selection);

  /// The selection whose [NumberRanges.ranges] back this view.
  final NumberRanges _selection;

  /// Whether this view contains no integers.
  @override
  bool get isEmpty => _selection.isEmpty;

  /// The number of integers in this view.
  @override
  int get length => _selection.valueCount;

  /// The smallest integer in this view.
  ///
  /// Throws a [StateError] if this view is empty.
  @override
  int get first => _selection.ranges.first.min;

  /// The largest integer in this view.
  ///
  /// Throws a [StateError] if this view is empty.
  @override
  int get last => _selection.ranges.last.max;

  /// A new iterator over the integers in this view in ascending order.
  @override
  Iterator<int> get iterator => _ValuesIterator._(_selection.ranges);

  /// The integer at the zero-based [index] in this view.
  ///
  /// Scans the intervals in [NumberRanges.ranges],
  /// using [NumberRange.valueCount] to skip whole intervals.
  ///
  /// Throws a [RangeError] if [index] is negative,
  /// or an [IndexError] if [index] is at least [length].
  @override
  int elementAt(int index) {
    RangeError.checkNotNegative(index, 'index');

    if (_valueAt(index) case final value?) {
      return value;
    }

    throw IndexError.withLength(index, length, indexable: this, name: 'index');
  }

  /// The integer at non-negative [index] in this view,
  /// or `null` if [index] is at least [length].
  int? _valueAt(int index) {
    var remaining = index;

    for (final range in _selection.ranges) {
      final count = range.valueCount;
      if (remaining < count) {
        return range.min + remaining;
      }

      remaining -= count;
    }

    return null;
  }

  /// Whether this view contains an integer equal to [element].
  ///
  /// Accepts integral [double] values (such as `3.0`)
  /// to match `int == num` equality in Dart.
  @override
  bool contains(Object? element) {
    if (element is! num || !element.isFinite) {
      return false;
    }

    // Dart considers 3.0 equal to 3, so accept doubles with no fractional part.
    final value = element.toInt();
    return value == element && _selection.contains(value);
  }

  /// The remaining integers in this view after skipping the first [count].
  ///
  /// Slices [_selection] with [NumberRanges.clip] so
  /// lookups on the returned view stay backed by intervals.
  ///
  /// Throws a [RangeError] if [count] is negative.
  @override
  Iterable<int> skip(int count) {
    RangeError.checkNotNegative(count, 'count');
    if (count == 0) {
      return this;
    }

    final start = _valueAt(count);
    if (start == null) {
      return const _Values._(.empty());
    }

    return _Values._(_selection.clip(start, last));
  }

  /// The first [count] integers, or this view if it contains fewer.
  ///
  /// Keeps the prefix backed by intervals so subsequent [skip] calls
  /// can skip whole intervals without adding potentially oversized counts.
  ///
  /// Throws a [RangeError] if [count] is negative.
  @override
  Iterable<int> take(int count) {
    RangeError.checkNotNegative(count, 'count');
    if (count == 0) {
      return const _Values._(.empty());
    }

    final end = _valueAt(count - 1);
    if (end == null) {
      return this;
    }

    return _Values._(_selection.clip(first, end));
  }
}

/// An iterator over the integers in sorted, non-overlapping intervals.
final class _ValuesIterator implements Iterator<int> {
  /// Creates an iterator positioned before the first integer in [_ranges].
  _ValuesIterator._(this._ranges);

  /// The canonical intervals this iterator visits in ascending order.
  final List<NumberRange> _ranges;

  /// The index in [_ranges] of the next interval to enter.
  int _nextIndex = 0;

  /// The [NumberRange.max] of the current interval.
  ///
  /// Starts equal to [_current] (`0`) so
  /// the first [moveNext] call loads the first interval.
  int _max = 0;

  /// Backing storage for [current].
  ///
  /// Starts at `0` to match [_max] before iteration begins.
  int _current = 0;

  /// The integer at this iterator's current position.
  @override
  int get current => _current;

  /// Advances this iterator to the next integer across [_ranges],
  /// returning `false` when none remain.
  @override
  bool moveNext() {
    if (_current < _max) {
      _current++;
      return true;
    }
    if (_nextIndex == _ranges.length) return false;

    final range = _ranges[_nextIndex++];
    _current = range.min;
    _max = range.max;
    return true;
  }
}
