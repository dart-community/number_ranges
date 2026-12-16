/// @docImport 'number_ranges.dart';
library;

import 'number_range.dart';
import 'range_separator.dart';

/// Parses [source] into [NumberRange] intervals without sorting or merging.
///
/// Used by [NumberRanges.parse] before normalization.
/// Every range in [source] must use [separator].
/// Returns an empty list if [source] is
/// empty or contains only ASCII whitespace.
///
/// Throws a [FormatException] with a zero-based UTF-16
/// [FormatException.offset] into [source]
/// if any item is malformed, descending,
/// or outside [NumberRange.minEndpoint] through [NumberRange.maxEndpoint].
List<NumberRange> parseRanges(String source, RangeSeparator separator) =>
    _Parser._(source, separator).parse();

/// A single-pass parser for comma-separated integers and inclusive ranges.
final class _Parser {
  /// Creates a parser at the start of [_source] expecting [_separator].
  _Parser._(this._source, this._separator);

  /// The input text this parser reads, stored on any [FormatException].
  final String _source;

  /// The separator this parser requires between range endpoints.
  final RangeSeparator _separator;

  /// The zero-based UTF-16 code unit offset of the next character to read.
  int _offset = 0;

  /// The UTF-16 code unit at [_offset], or `-1` at the end of [_source].
  int get _current =>
      _offset < _source.length ? _source.codeUnitAt(_offset) : -1;

  /// Whether [_offset] is at a comma ([_comma]) or the end of [_source].
  bool get _atItemEnd => _offset == _source.length || _current == _comma;

  /// Parses all comma-separated items in [_source].
  ///
  /// Returns an empty list if [_source] is
  /// empty or contains only ASCII whitespace.
  /// Otherwise, requires an item after every comma.
  List<NumberRange> parse() {
    _skipWhitespace();
    if (_offset == _source.length) {
      return const [];
    }

    final ranges = [_parseItem('Expected an integer.')];
    while (_take(_comma)) {
      _skipWhitespace();
      ranges.add(_parseItem('Expected an integer after the comma.'));
    }
    return ranges;
  }

  /// Parses one integer or inclusive range and any trailing whitespace.
  ///
  /// Passes [missingMin] to [_parseInteger] for the first endpoint.
  NumberRange _parseItem(String missingMin) {
    final min = _parseInteger(missingMin);
    _skipWhitespace();
    if (_atItemEnd) {
      return NumberRange.inclusive(min, min);
    }

    _parseSeparator();
    _skipWhitespace();
    final maxOffset = _offset;
    final max = _parseInteger('Expected an integer after the range separator.');
    _skipWhitespace();

    // Only suggest swapping endpoints once the entire item is well formed.
    if (!_atItemEnd) {
      _throwFormatException('Expected a comma between items.');
    }

    if (max < min) {
      final corrected = NumberRange.inclusive(max, min);
      _throwFormatException(
        'The maximum $max is less than the minimum $min. '
        'Use ${corrected.format(separator: _separator)} instead.',
        maxOffset,
      );
    }

    return NumberRange.inclusive(min, max);
  }

  /// Consumes [_separator] at [_offset].
  ///
  /// Throws a [FormatException] if [_source] doesn't
  /// match [_separator] at [_offset].
  void _parseSeparator() {
    switch (_separator) {
      case .hyphen:
        if (!_take(_minus)) {
          _throwFormatException('Expected a comma or a hyphen (-).');
        }
      case .dots:
        if (!_take(_dot)) {
          _throwFormatException('Expected a comma or two dots (..).');
        }
        if (!_take(_dot)) {
          _throwFormatException(
            'Expected a second dot immediately after the first.',
          );
        }
    }
  }

  /// Parses an ASCII decimal integer within the allowed [NumberRange] bounds.
  ///
  /// Normalizes `-0` to `0`.
  ///
  /// Throws a [FormatException] if the integer is missing or invalid.
  /// Uses [missing] at a comma or the end of input and
  /// adds a syntax hint for unexpected starting characters.
  /// A minus sign (`-`) without a digit immediately after it
  /// has its own error message.
  ///
  /// Reports overflow at the first digit that would make
  /// the absolute value exceed [NumberRange.maxEndpoint].
  int _parseInteger(String missing) {
    final negative = _take(_minus);
    var digit = _current;
    if (!_isDigit(digit)) {
      var message = missing;
      if (negative) {
        message = 'Expected a digit (0-9) immediately after the minus sign.';
      } else if (!_atItemEnd) {
        message += ' Use digits 0-9 with an optional leading minus sign (-).';
      }
      _throwFormatException(message);
    }

    const maxPrefix = NumberRange.maxEndpoint ~/ 10;
    const maxLastDigit = NumberRange.maxEndpoint % 10;
    var value = 0;
    do {
      final next = digit - _zero;
      // Check the prefix before multiplying to avoid rounding on the web.
      if (value > maxPrefix || (value == maxPrefix && next > maxLastDigit)) {
        _throwFormatException(
          'Integer out of range. '
          'Use a value from ${NumberRange.minEndpoint} '
          'to ${NumberRange.maxEndpoint}.',
        );
      }
      value = value * 10 + next;
      _offset++;
      digit = _current;
    } while (_isDigit(digit));

    return negative && value != 0 ? -value : value;
  }

  /// Advances [_offset] and returns `true` if [_current] equals [code].
  bool _take(int code) {
    if (_current != code) {
      return false;
    }

    _offset++;
    return true;
  }

  /// Advances [_offset] past any leading ASCII whitespace ([_isWhitespace]).
  void _skipWhitespace() {
    while (_isWhitespace(_current)) {
      _offset++;
    }
  }

  /// Throws a [FormatException] for [_source] with [message].
  ///
  /// Uses [offset] as [FormatException.offset], defaulting to [_offset].
  Never _throwFormatException(String message, [int? offset]) =>
      throw FormatException(message, _source, offset ?? _offset);
}

/// Whether [code] is an ASCII decimal digit (`0` through `9`).
bool _isDigit(int code) => code >= _zero && code <= _nine;

/// Whether [code] is ASCII whitespace.
///
/// Matches [_space] (`0x20`) and
/// [_tab] through [_carriageReturn] (`0x09` through `0x0D`).
bool _isWhitespace(int code) =>
    code == _space || (code >= _tab && code <= _carriageReturn);

/// The ASCII code unit for `-` (minus sign and [RangeSeparator.hyphen]).
const int _minus = 0x2d;

/// The ASCII code unit for `.`, used in [RangeSeparator.dots].
const int _dot = 0x2e;

/// The ASCII code unit for `,`, used to separate items.
const int _comma = 0x2c;

/// The ASCII code unit for `0`, the first decimal digit.
const int _zero = 0x30;

/// The ASCII code unit for `9`, the last decimal digit.
const int _nine = 0x39;

/// The ASCII code unit for a space (`' '`).
const int _space = 0x20;

/// The ASCII code unit for a horizontal tab (`'\t'`).
const int _tab = 0x09;

/// The ASCII code unit for a carriage return (`'\r'`).
const int _carriageReturn = 0x0d;
