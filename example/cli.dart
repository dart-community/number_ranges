import 'dart:io';

import 'package:number_ranges/number_ranges.dart';

// Select pages from a ten-page document.
// Run `dart run example/cli.dart '1, 4-7, 12'` or try '1,,3' for invalid input.
void main(List<String> arguments) {
  const pageCount = 10;
  const usageError = 64;

  final input = arguments.singleOrNull;
  if (input == null) {
    stderr.writeln("Usage: dart run example/cli.dart '1, 4-7, 12'");
    exitCode = usageError;
    return;
  }

  try {
    final pages = NumberRanges.parse(input).clip(1, pageCount);
    stdout.writeln(pages.isEmpty ? 'No pages selected.' : 'Pages: $pages');
  } on FormatException catch (error) {
    // Printing the exception shows where parsing failed in the input.
    stderr.writeln(error);
    exitCode = usageError;
  }
}
