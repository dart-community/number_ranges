/// @docImport 'src/number_range.dart';
/// @docImport 'src/number_ranges.dart';
/// @docImport 'src/range_separator.dart';
///
/// Inclusive integer intervals and selections, with parsing and formatting.
///
/// A [NumberRange] is a single nonempty interval
/// from [NumberRange.min] through [NumberRange.max].
/// A [NumberRanges] selection holds an
/// immutable set of integers as sorted, non-overlapping intervals:
///
/// - Parse text such as `1,3-8,11`
///   with [NumberRanges.parse] or [NumberRanges.tryParse].
/// - Build selections from integers with [NumberRanges.fromValues],
///   from intervals with [NumberRanges.fromRanges],
///   or create an empty selection with [NumberRanges.empty].
/// - Inspect selections with [NumberRanges.contains],
///   [NumberRanges.valueCount], [NumberRanges.values],
///   and [NumberRanges.ranges].
/// - Restrict or combine selections with [NumberRanges.clip],
///   [NumberRanges.union], [NumberRanges.intersection],
///   and [NumberRanges.difference].
///
/// ```dart
/// final pages = NumberRanges.parse('1, 3-6, 5-8, 11');
/// print(pages); // 1,3-8,11
/// print(pages.valueCount); // 8
/// print(pages.contains(7)); // true
/// print(pages.clip(1, 5)); // 1,3-5
/// ```
///
/// Ranges use [RangeSeparator.hyphen] (`-`) by default.
/// Pass [RangeSeparator.dots] (`..`) to [NumberRanges.parse],
/// [NumberRanges.tryParse], [NumberRanges.format], or [NumberRange.format]
/// to read or write ranges such as `-5..-2`.
library;

export 'src/number_range.dart' show NumberRange;
export 'src/number_ranges.dart' show NumberRanges;
export 'src/range_separator.dart' show RangeSeparator;
