/// Tests for [CognitiveComplexityAnalyzer], which penalizes nesting and control-flow breaks.
library;

import 'package:splendid_code_quality/cognitive_complexity/cognitive_complexity_analyzer.dart';
import 'package:test/test.dart';

/// Runs the cognitive complexity analyzer tests.
void main() {
  final CognitiveComplexityAnalyzer analyzer = CognitiveComplexityAnalyzer();

  /// Returns the complexity of [body] wrapped in a function.
  int complexityOf(String body) => analyzer.analyze('int f(int a, int b, int? c) {\n$body\nreturn 0;\n}').complexity;

  group('CognitiveComplexityAnalyzer', () {
    /// Unlike cyclomatic complexity, the base value is zero.
    test('empty source has complexity 0', () {
      expect(analyzer.analyze('').complexity, 0);
    });

    /// A top-level return is not a flow break.
    test('straight-line code has complexity 0', () {
      expect(complexityOf('int x = a + b;'), 0);
    });

    /// A structure at nesting depth 0 costs 1.
    test('an if statement costs 1', () {
      expect(complexityOf('if (a > 0) {}'), 1);
    });

    /// Each nesting level adds its depth to the cost: 1 for the outer if, 1 + 1 for the inner.
    test('nested structures cost more', () {
      expect(complexityOf('if (a > 0) { if (b > 0) {} }'), 3);
    });

    /// Three levels cost 1 + 2 + 3.
    test('nesting penalty grows with each level', () {
      expect(complexityOf('if (a > 0) { if (b > 0) { if (c != null) {} } }'), 6);
    });

    /// Sequential structures at the same depth do not compound.
    test('sequential structures are not penalized', () {
      expect(complexityOf('if (a > 0) {} if (b > 0) {}'), 2);
    });

    /// Every loop form costs 1 at depth 0.
    test('loops cost 1 each', () {
      expect(complexityOf('for (int i = 0; i < a; i++) {}'), 1);
      expect(complexityOf('while (a > 0) {}'), 1);
      expect(complexityOf('do {} while (a > 0);'), 1);
    });

    /// A switch costs 1 regardless of how many cases it has.
    test('a switch costs 1 regardless of case count', () {
      expect(complexityOf('switch (a) { case 1: case 2: case 3: a++; }'), 1);
    });

    /// A catch clause costs 1 at depth 0.
    test('a catch clause costs 1', () {
      expect(complexityOf('try {} catch (e) {}'), 1);
    });

    /// A ternary costs 1, and nesting one inside another costs 1 + 2.
    test('conditional expressions count, with nesting', () {
      expect(complexityOf('int x = a > 0 ? 1 : 2;'), 1);
      expect(complexityOf('int x = a > 0 ? (b > 0 ? 1 : 2) : 3;'), 3);
    });

    /// A run of logical operators is a single increment.
    test('a sequence of logical operators costs 1', () {
      expect(complexityOf('bool x = a > 0 && b > 0 && a < 5;'), 1);
      expect(complexityOf('bool x = a > 0 && b > 0 || a < 5;'), 1);
    });

    /// Arithmetic and comparison operators are free.
    test('non-logical operators cost nothing', () {
      expect(complexityOf('bool x = a + b > a - b;'), 0);
    });

    /// A `break` inside a loop adds 1 on top of the loop's cost.
    test('break and continue cost 1 each', () {
      expect(complexityOf('while (a > 0) { break; }'), 2);
      expect(complexityOf('while (a > 0) { continue; }'), 2);
    });

    /// A return inside a nested structure is a flow break, but one at depth 0 is not.
    test('returns count only when nested', () {
      expect(complexityOf('if (a > 0) { return 1; }'), 2);
    });

    /// A throw always adds 1.
    test('throw costs 1', () {
      expect(complexityOf("throw Exception('x');"), 1);
    });

    /// Source with syntax errors still produces a result rather than throwing.
    test('does not throw on invalid source', () {
      expect(() => analyzer.analyze('void f( { if ('), returnsNormally);
    });
  });
}
