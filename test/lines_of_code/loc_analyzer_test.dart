/// Tests for [LocAnalyzer], which counts code, comment, and blank lines.
library;

import 'package:splendid_code_quality/lines_of_code/loc_analyzer.dart';
import 'package:test/test.dart';

/// Runs the lines of code analyzer tests.
void main() {
  final LocAnalyzer analyzer = LocAnalyzer();

  group('LocAnalyzer', () {
    /// An empty string is one blank line, because splitting on newlines yields a single empty entry.
    test('treats empty source as a single blank line', () {
      final LocResult result = analyzer.analyze('');

      expect(result.totalLines, 1);
      expect(result.blankLines, 1);
      expect(result.codeLines, 0);
      expect(result.commentLines, 0);
    });

    /// Plain statements are code lines.
    test('counts code lines', () {
      final LocResult result = analyzer.analyze('int a = 1;\nint b = 2;\nint c = 3;');

      expect(result.totalLines, 3);
      expect(result.codeLines, 3);
    });

    /// Whitespace-only lines are blank.
    test('counts blank lines, including whitespace-only lines', () {
      final LocResult result = analyzer.analyze('int a = 1;\n\n   \t\nint b = 2;');

      expect(result.blankLines, 2);
      expect(result.codeLines, 2);
      expect(result.totalLines, 4);
    });

    /// Both `//` and `///` comment lines count as comments.
    test('counts single-line and documentation comments', () {
      final LocResult result = analyzer.analyze('// plain\n/// doc\nint a = 1;');

      expect(result.commentLines, 2);
      expect(result.codeLines, 1);
    });

    /// Indented comments are still comments.
    test('counts indented comments', () {
      final LocResult result = analyzer.analyze('void f() {\n    // note\n}');

      expect(result.commentLines, 1);
      expect(result.codeLines, 2);
    });

    /// Every line from `/*` through `*/` is a comment line.
    test('counts every line of a multi-line block comment', () {
      final LocResult result = analyzer.analyze('/*\n * body\n */\nint a = 1;');

      expect(result.commentLines, 3);
      expect(result.codeLines, 1);
    });

    /// A block comment opened and closed on one line is one comment line.
    test('counts a single-line block comment', () {
      final LocResult result = analyzer.analyze('/* note */\nint a = 1;');

      expect(result.commentLines, 1);
      expect(result.codeLines, 1);
    });

    /// A line with code followed by a trailing comment is code.
    test('counts code with a trailing comment as code', () {
      final LocResult result = analyzer.analyze('int a = 1; // trailing');

      expect(result.codeLines, 1);
      expect(result.commentLines, 0);
    });

    /// The three categories always add up to the total.
    test('code, comment, and blank lines sum to total lines', () {
      final LocResult result = analyzer.analyze('// c\n\nint a = 1;\n/* b\n */\n\nint z = 2;');

      expect(result.codeLines + result.commentLines + result.blankLines, result.totalLines);
    });
  });
}
