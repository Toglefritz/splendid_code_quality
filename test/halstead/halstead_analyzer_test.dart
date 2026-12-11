/// Tests for [HalsteadAnalyzer], which derives volume, difficulty, and effort from operators and operands.
library;

import 'dart:math' as math;

import 'package:splendid_code_quality/halstead/halstead_analyzer.dart';
import 'package:test/test.dart';

/// Runs the Halstead analyzer tests.
void main() {
  final HalsteadAnalyzer analyzer = HalsteadAnalyzer();

  group('HalsteadAnalyzer', () {
    /// With no operators or operands every metric is zero, including the guarded divisions.
    test('empty source yields all zeros', () {
      final HalsteadResult result = analyzer.analyze('');

      expect(result.uniqueOperators, 0);
      expect(result.uniqueOperands, 0);
      expect(result.totalOperators, 0);
      expect(result.totalOperands, 0);
      expect(result.vocabulary, 0);
      expect(result.length, 0);
      expect(result.volume, 0);
      expect(result.difficulty, 0);
      expect(result.effort, 0);
    });

    /// `a + b` has one operator (+) and two operands (a, b).
    ///
    /// Vocabulary 3, length 3, volume 3 * log2(3), difficulty (1 / 2) * (2 / 2), effort volume * difficulty.
    test('computes metrics for a simple expression', () {
      final HalsteadResult result = analyzer.analyze('int f(int a, int b) => a + b;');

      expect(result.uniqueOperators, 1);
      expect(result.uniqueOperands, 2);
      expect(result.totalOperators, 1);
      expect(result.totalOperands, 2);
      expect(result.vocabulary, 3);
      expect(result.length, 3);
      expect(result.volume, closeTo(3 * (math.log(3) / math.ln2), 1e-9));
      expect(result.difficulty, closeTo(0.5, 1e-9));
      expect(result.effort, closeTo(result.volume * 0.5, 1e-9));
    });

    /// Repeating an operator or operand raises the totals but not the unique counts.
    ///
    /// `a + a + a` has operator + twice and operand a three times: vocabulary 2, length 5, volume 5, difficulty
    /// (1 / 2) * (3 / 1) = 1.5, effort 7.5.
    test('distinguishes unique from total counts', () {
      final HalsteadResult result = analyzer.analyze('int f(int a) => a + a + a;');

      expect(result.uniqueOperators, 1);
      expect(result.totalOperators, 2);
      expect(result.uniqueOperands, 1);
      expect(result.totalOperands, 3);
      expect(result.volume, closeTo(5, 1e-9));
      expect(result.difficulty, closeTo(1.5, 1e-9));
      expect(result.effort, closeTo(7.5, 1e-9));
    });

    /// Literals of every kind are operands.
    test('counts literals as operands', () {
      final HalsteadResult result = analyzer.analyze("void f() { g(1, 2.5, 'x', true, null); }");

      // g plus five literals.
      expect(result.uniqueOperands, 6);
      expect(result.totalOperands, 6);
    });

    /// Keywords and calls are operators.
    test('counts control-flow keywords and calls as operators', () {
      final HalsteadResult result = analyzer.analyze('''
int f(int a) {
  if (a > 0) {
    return g(a);
  }
  return 0;
}
''');

      // if, >, return, () are unique; return appears twice.
      expect(result.uniqueOperators, 4);
      expect(result.totalOperators, 5);
    });

    /// More code must never reduce volume.
    test('volume grows as code grows', () {
      final HalsteadResult small = analyzer.analyze('int f(int a) => a + 1;');
      final HalsteadResult large = analyzer.analyze('int f(int a) => a + 1 - 2 * 3 / 4;');

      expect(large.volume, greaterThan(small.volume));
    });

    /// Source with syntax errors still produces a result rather than throwing.
    test('does not throw on invalid source', () {
      expect(() => analyzer.analyze('void f( { if ('), returnsNormally);
    });
  });
}
