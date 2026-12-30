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

    group('operators', () {
      /// Each case is a snippet containing exactly the operators named, as (unique, total) counts.
      final Map<String, (String, int, int)> cases = <String, (String, int, int)>{
        'prefix operators': ('bool f(bool a) => !a;', 1, 1),
        'postfix operators': ('void f(int a) { a++; }', 1, 1),
        'assignment operators': ('void f(int a) { a = 1; a += 2; }', 2, 2),
        'method invocations': ('void f() { g(); g(); }', 1, 2),
        'function expression invocations': ('void f() { g()(); }', 1, 2),
        'instance creation': ('Object f() => new Object();', 1, 1),
        'if': ('void f(bool a) { if (a) {} }', 1, 1),
        'for': ('void f() { for (;;) {} }', 1, 1),
        'while': ('void f(bool a) { while (a) {} }', 1, 1),
        'do': ('void f(bool a) { do {} while (a); }', 1, 1),
        'switch': ('void f(int a) { switch (a) {} }', 1, 1),
        'return': ('int f() { return 1; }', 1, 1),
        'break': ('void f() { for (;;) { break; } }', 2, 2),
        'continue': ('void f() { for (;;) { continue; } }', 2, 2),
        'throw': ('void f() { throw 1; }', 1, 1),
        'try and catch': ('void f() { try {} catch (e) {} }', 2, 2),
        'conditional expression': ('int f(bool a) => a ? 1 : 2;', 1, 1),
      };

      for (final MapEntry<String, (String, int, int)> entry in cases.entries) {
        final (String source, int unique, int total) = entry.value;

        /// Verifies the operator counts for one kind of construct.
        test('counts ${entry.key}', () {
          final HalsteadResult result = analyzer.analyze(source);

          expect(result.uniqueOperators, unique);
          expect(result.totalOperators, total);
        });
      }
    });

    group('operands', () {
      /// Each case is a snippet containing only the operands named, as (unique, total) counts.
      final Map<String, (String, int, int)> cases = <String, (String, int, int)>{
        'integer literals': ('void f() { g(1, 1, 2); }', 3, 4),
        'double literals': ('void f() { g(1.5, 1.5); }', 2, 3),
        'string literals': ("void f() { g('a', 'b'); }", 3, 3),
        'boolean literals': ('void f() { g(true, false); }', 3, 3),
        'null literals': ('void f() { g(null, null); }', 2, 3),
        'identifiers': ('void f() { g(a, b, a); }', 3, 4),
      };

      for (final MapEntry<String, (String, int, int)> entry in cases.entries) {
        final (String source, int unique, int total) = entry.value;

        /// Verifies the operand counts for one kind of operand, including the callee `g`.
        test('counts ${entry.key}', () {
          final HalsteadResult result = analyzer.analyze(source);

          expect(result.uniqueOperands, unique);
          expect(result.totalOperands, total);
        });
      }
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
