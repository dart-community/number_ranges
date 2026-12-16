## 0.1.0-wip

Initial release of `number_ranges`.

- Parse and format comma-separated integers and inclusive ranges with
  `NumberRanges.parse`, `NumberRanges.tryParse`, and `format`,
  supporting `RangeSeparator.hyphen` (`-`) and `RangeSeparator.dots` (`..`).
- Represent single inclusive intervals with `NumberRange.inclusive`,
  bounded by `NumberRange.minEndpoint` and `NumberRange.maxEndpoint`.
- Build immutable, canonical selections with `NumberRanges.fromValues`,
  `NumberRanges.fromRanges`, and `NumberRanges.empty`.
- Inspect selections with `isEmpty`, `isNotEmpty`, `contains`,
  `valueCount`, `ranges`, and lazy ascending `values`.
- Clip selections to bounds with `clip` and
  combine them with `union`, `intersection`, and `difference`.
