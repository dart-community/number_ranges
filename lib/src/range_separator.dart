/// @docImport 'number_range.dart';
/// @docImport 'number_ranges.dart';
library;

/// The separator between the endpoints of an inclusive range.
///
/// Pass a separator to [NumberRanges.parse] or [NumberRanges.tryParse]
/// to choose the range syntax they accept,
/// or to [NumberRanges.format] or [NumberRange.format]
/// to choose the range syntax they write.
/// Every range in a single call uses the same separator,
/// defaulting to [hyphen].
///
/// All other syntax rules remain the same:
/// ranges include both endpoints,
/// commas (`,`) separate items,
/// and a leading minus sign (`-`) marks a negative integer.
enum RangeSeparator {
  /// A single ASCII hyphen (`-`), as in `3-8` or `-5--2`.
  ///
  /// Used by default when parsing and formatting,
  /// and always used by [NumberRange.toString] and [NumberRanges.toString].
  hyphen('-'),

  /// Two consecutive ASCII dots (`..`), as in `3..8` or `-5..-2`.
  ///
  /// Keeps ranges readable when endpoints are negative.
  /// Ranges remain inclusive, so `3..8` includes `8`.
  dots('..');

  /// Creates a range separator with the literal [text].
  const RangeSeparator(this.text);

  /// The text this separator places between distinct endpoints.
  ///
  /// Equal to `'-'` for [hyphen] and `'..'` for [dots].
  final String text;
}
