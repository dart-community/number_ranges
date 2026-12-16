import 'package:number_ranges/number_ranges.dart';

void selectPages() {
  const pageCount = 10;
  final requested = NumberRanges.parse('1, 3-6, 5-8, 11');
  final pages = requested.clip(1, pageCount);
  print('Requested pages: $requested'); // 1,3-8,11
  print('Selected pages: $pages'); // 1,3-8

  // Each operation leaves the original selection unchanged.
  final appendix = NumberRanges.fromRanges([.inclusive(7, pageCount)]);
  print('Without the appendix: ${pages.difference(appendix)}'); // 1,3-6
  print('With the full appendix: ${pages.union(appendix)}'); // 1,3-10
  print('Selected appendix pages: ${pages.intersection(appendix)}'); // 7-8
}

void highlightLines() {
  const lines = [
    'void main() {',
    '  const answer = 42;',
    '  print(answer);',
    '}',
  ];
  final highlights = NumberRanges.fromValues({2, 3});

  print('Highlighted lines: $highlights');
  for (final (index, line) in lines.indexed) {
    // Line numbers start at 1, but list indices start at 0.
    final number = index + 1;
    final marker = highlights.contains(number) ? '>' : ' ';
    print('$marker $number $line');
  }
}

void selectDays() {
  // Negative offsets represent days before the event.
  // Two dots keep ranges with negative endpoints readable.
  final days = NumberRanges.parse('-5..-2, 0, 3..6', separator: .dots);
  final formatted = days.format(separator: .dots);
  print('Days relative to the event: $formatted'); // -5..-2,0,3..6
  print('Includes the day of the event: ${days.contains(0)}'); // true
}

void previewIds() {
  final ids = NumberRanges.parse('1-1000000000');
  final values = ids.values;
  print('Stored ID ranges: ${ids.ranges.length}'); // 1
  print('Number of IDs: ${values.length}'); // 1000000000
  print('First three IDs: ${values.take(3).join(', ')}'); // 1, 2, 3
  print('Last ID: ${values.last}'); // 1000000000
}

void main() {
  selectPages();
  highlightLines();
  selectDays();
  previewIds();
}
