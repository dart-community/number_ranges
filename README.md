Parse, combine, and format inclusive integer ranges such as `1,3-8,11` in Dart.
Use them to select pages, highlight lines, or filter IDs.

## Get started

`number_ranges` runs on native and web platforms with Dart 3.13 or later.

To use `number_ranges`, first add it as a dependency:

```sh
dart pub add number_ranges
```

Then import the `number_ranges.dart` library in your Dart code:

```dart
import 'package:number_ranges/number_ranges.dart';

void main() {
  final pages = NumberRanges.parse('1, 3-6, 5-8, 11');

  print(pages); // 1,3-8,11
  print(pages.valueCount); // 8
  print(pages.contains(7)); // true
  print(pages.clip(1, 5)); // 1,3-5
}
```

A `NumberRanges` selection is an immutable set of integers
stored as sorted, non-overlapping `NumberRange` intervals.
It ignores duplicate integers and merges overlapping or adjacent intervals.

## Range syntax

Separate integers and ranges with commas.
The default range separator, `RangeSeparator.hyphen`, is an ASCII hyphen (`-`).
Ranges include both endpoints, so `3-6` selects 3, 4, 5, and 6.

| Input | Selected integers | Formatted selection |
| --- | --- | --- |
| `5, 1-3, 2, 4` | 1, 2, 3, 4, 5 | `1-5` |
| `002, 3, 7-7` | 2, 3, 7 | `2-3,7` |
| `-5--2, 0` | −5, −4, −3, −2, 0 | `-5--2,0` |
| `-2 - 1` | −2, −1, 0, 1 | `-2-1` |
| `-0` | 0 | `0` |
| Empty or ASCII whitespace only | None | Empty string |

Use ASCII digits (`0` through `9`) without thousands separators.
Commas always separate items, so `1,000` selects `0` and `1`.
Leading zeros are allowed, and `-0` normalizes to `0`.
For negative integers, place `-` immediately before the first digit.
ASCII whitespace can surround items and range separators.

### Range separators

Two dots can make negative endpoints easier to read, as in `-5..-2`.
Pass `separator: RangeSeparator.dots` to `parse`, `tryParse`, or `format`.
Dotted ranges remain inclusive. The two dots must be consecutive.

```dart
final offsets = NumberRanges.parse('-5..-2, 0, 3..6', separator: .dots);

print(offsets.format(separator: .dots)); // -5..-2,0,3..6
print(offsets.ranges.first.format(separator: .dots)); // -5..-2
print(offsets); // -5--2,0,3-6
```

`parse` and `tryParse` require the chosen separator throughout the input.
`toString()` always uses hyphens.
To read and write dotted ranges,
pass `separator: .dots` to both `parse` and `format`.

### Endpoint limits

Endpoints range from `NumberRange.minEndpoint` (`-4503599627370495`)
to `NumberRange.maxEndpoint` (`4503599627370495`), inclusive.
The full range contains 2⁵³ − 1 integers, so `valueCount` stays exact
even when Dart compiles to JavaScript.

## Validate input

Empty input or input containing only ASCII whitespace selects nothing.
If any item is invalid, parsing fails for the entire string.
Common errors include empty items (`1,,3`), missing endpoints (`2-`),
descending ranges (`4-1`), leading plus signs (`+3`), and out-of-range integers.

`NumberRanges.tryParse` returns `null` on invalid input.

```dart
print(NumberRanges.tryParse('4-1')); // null
print(NumberRanges.tryParse('1..3', separator: .hyphen)); // null
print(NumberRanges.tryParse('1..3', separator: .dots)); // 1-3
print(NumberRanges.tryParse('  ')?.isEmpty); // true
```

Use `NumberRanges.parse` when you need error details.
It throws a `FormatException` with a descriptive `message`,
the input `source`, and the zero-based UTF-16 `offset` of the failure.

```dart
try {
  // Uses an en dash (–) instead of an ASCII hyphen (-).
  NumberRanges.parse('1–3');
} on FormatException catch (error) {
  print(error.message); // Expected a comma or a hyphen (-).
  print(error.offset); // 1
}
```

## Build selections

- `NumberRanges.fromValues` accepts integers in any order, ignores duplicates,
  and groups consecutive integers into intervals.
- `NumberRanges.fromRanges` sorts and merges intervals built with
  `NumberRange.inclusive(min, max)`. Equal endpoints represent one integer.
- `const NumberRanges.empty()` selects nothing.

```dart
const empty = NumberRanges.empty();
final single = NumberRange.inclusive(4, 4);
final fromValues = NumberRanges.fromValues([5, 2, 1, 3, 2]);
final fromRanges = NumberRanges.fromRanges([
  .inclusive(1, 3),
  .inclusive(5, 5),
]);

print(empty.isEmpty); // true
print(single); // 4
print(fromValues); // 1-3,5
print(fromValues == fromRanges); // true
```

Two selections are equal if they contain the same integers.

`NumberRange.inclusive` throws an `ArgumentError` if `max < min`.
Both `NumberRange.inclusive` and `NumberRanges.fromValues` throw a `RangeError`
for integers outside the [endpoint limits](#endpoint-limits).

## Clip and combine selections

Clipping and combining selections leave the inputs unchanged.

`clip(min, max)` keeps selected integers from `min` through `max`, inclusive.
It accepts any `int` bounds.
If `min > max`, the result is empty,
so `pages.clip(1, pageCount)` works even when `pageCount` is zero.

Use `union` for integers in either selection,
`intersection` for integers in both,
and `difference` for integers in the first selection only.

```dart
final requested = NumberRanges.parse('1-3, 5, 9-12');
final available = requested.clip(1, 10);
final chapter = NumberRanges.fromRanges([.inclusive(3, 6)]);

print(available); // 1-3,5,9-10
print(available.union(chapter)); // 1-6,9-10
print(available.intersection(chapter)); // 3,5
print(available.difference(chapter)); // 1-2,9-10
```

## Inspect selections

- `isEmpty` and `isNotEmpty` check whether any integers are selected.
- `contains(value)` checks membership and `valueCount` counts integers.
  Both work on a selection or a single interval.
- `ranges` exposes the unmodifiable list of `NumberRange` intervals,
  each with `min` and `max` endpoints.
- `values` yields integers lazily in ascending order.
  Use `values.elementAt(index)` for zero-based lookups or
  `values.skip(offset).take(count)` to read a slice by position.
  For a nonempty selection, `values.first` and `values.last` give
  the smallest and largest integers.

```dart
final ids = NumberRanges.parse('1-3, 7-10');

print(ids.ranges.length); // 2
print(ids.ranges.first.min); // 1
print(ids.ranges.first.valueCount); // 3
print(ids.valueCount); // 7
print(ids.contains(5)); // false
print(ids.values.skip(2).take(3)); // (3, 7, 8)
print(ids.values.elementAt(3)); // 7
print(ids.values.last); // 10
```

## Large selections

A billion consecutive integers fit in one interval.
Membership checks, counting, clipping, and set operations
work directly on intervals without expanding them into individual integers.
On `values`, `skip` and `take` also work directly on intervals,
while `toList()` visits every selected integer.

```dart
final allIds = NumberRanges.parse('1-1000000000');
final reserved = NumberRanges.parse('1-2, 500000000');
final available = allIds.difference(reserved);

print(available.ranges.length); // 2
print(available.valueCount); // 999999997
print(available.contains(500000000)); // false
print(available.values.take(3)); // (3, 4, 5)
```
