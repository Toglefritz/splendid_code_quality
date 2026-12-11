/// Tests for [CyclomaticComplexityAnalyzer], which counts decision points.
library;

import 'package:splendid_code_quality/cyclomatic_complexity/cyclomatic_complexity_analyzer.dart';
import 'package:test/test.dart';

/// Runs the cyclomatic complexity analyzer tests.
void main() {
  final CyclomaticComplexityAnalyzer analyzer = CyclomaticComplexityAnalyzer();

  /// Returns the complexity of [body] wrapped in a function.
  int complexityOf(String body) => analyzer.analyze('void f(int a, int b, int? c) {\n$body\n}').complexity;

  group('CyclomaticComplexityAnalyzer', () {
    /// Straight-line code has exactly one path.
    test('empty source has the base complexity of 1', () {
      expect(analyzer.analyze('').complexity, 1);
    });

    /// A function with no branches has the base complexity.
    test('straight-line code has complexity 1', () {
      expect(complexityOf('int x = a + b;'), 1);
    });

    /// Each `if` adds one path.
    test('counts if statements', () {
      expect(complexityOf('if (a > 0) {}'), 2);
    });

    /// An `else if` is a second `if`, so it adds a second path.
    test('counts else-if chains', () {
      expect(complexityOf('if (a > 0) {} else if (b > 0) {} else {}'), 3);
    });

    /// All loop forms add one path each.
    test('counts for, for-in, while, and do loops', () {
      expect(complexityOf('for (int i = 0; i < a; i++) {}'), 2);
      expect(complexityOf('for (final int i in <int>[a]) {}'), 2);
      expect(complexityOf('while (a > 0) {}'), 2);
      expect(complexityOf('do {} while (a > 0);'), 2);
    });

    /// Each `catch` adds one path.
    test('counts catch clauses', () {
      expect(complexityOf('try {} catch (e) {}'), 2);
      expect(complexityOf('try {} on FormatException {} catch (e) {}'), 3);
    });

    /// The ternary operator is a decision.
    test('counts conditional expressions', () {
      expect(complexityOf('int x = a > 0 ? 1 : 2;'), 2);
    });

    /// Short-circuit operators each add a path.
    test('counts &&, ||, and ?? operators', () {
      expect(complexityOf('bool x = a > 0 && b > 0;'), 2);
      expect(complexityOf('bool x = a > 0 || b > 0;'), 2);
      expect(complexityOf('int x = c ?? 0;'), 2);
      expect(complexityOf('bool x = a > 0 && b > 0 || a < 0;'), 3);
    });

    /// Operators that do not branch must not count.
    test('ignores non-branching operators', () {
      expect(complexityOf('int x = a + b * a - b;'), 1);
      expect(complexityOf('bool x = a == b;'), 1);
    });

    /// Each `case` of a classic switch adds one path.
    test('counts switch cases', () {
      expect(complexityOf('switch (a) { case 1: break; case 2: break; }'), 3);
    });

    /// Decision points in nested structures all add up.
    test('sums decision points across nesting', () {
      expect(complexityOf('for (int i = 0; i < a; i++) { if (i > 1 && b > 0) {} }'), 4);
    });

    /// Source with syntax errors still produces a result rather than throwing.
    test('does not throw on invalid source', () {
      expect(() => analyzer.analyze('void f( { if ('), returnsNormally);
    });
  });
}
