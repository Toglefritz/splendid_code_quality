/// Tests for [DepthOfInheritanceAnalyzer], which measures how deep class hierarchies go.
library;

import 'package:splendid_code_quality/depth_of_inheritance/depth_of_inheritance_analyzer.dart';
import 'package:test/test.dart';

/// Runs the depth of inheritance analyzer tests.
void main() {
  final DepthOfInheritanceAnalyzer analyzer = DepthOfInheritanceAnalyzer();

  group('DepthOfInheritanceAnalyzer', () {
    /// No classes means no depth and no entries.
    test('source with no classes has depth 0', () {
      final InheritanceResult result = analyzer.analyze('void main() {}');

      expect(result.maxDepth, 0);
      expect(result.classDepths, isEmpty);
    });

    /// A class without `extends` is the root of its hierarchy.
    test('a class with no superclass has depth 0', () {
      final InheritanceResult result = analyzer.analyze('class A {}');

      expect(result.classDepths, <String, int>{'A': 0});
      expect(result.maxDepth, 0);
    });

    /// Extending `Object` explicitly is the same as extending nothing.
    test('a class extending Object has depth 0', () {
      final InheritanceResult result = analyzer.analyze('class A extends Object {}');

      expect(result.classDepths['A'], 0);
    });

    /// A class extending a class defined in the same source is one deeper than that class.
    test('computes depth through a chain of local classes', () {
      final InheritanceResult result = analyzer.analyze('''
class A {}
class B extends A {}
class C extends B {}
class D extends C {}
''');

      expect(result.classDepths, <String, int>{'A': 0, 'B': 1, 'C': 2, 'D': 3});
      expect(result.maxDepth, 3);
    });

    /// A superclass declared outside the analyzed source is assumed to be a root, so the subclass has depth 1.
    test('a class extending an unknown external class has depth 1', () {
      final InheritanceResult result = analyzer.analyze('class W extends StatelessWidget {}');

      expect(result.classDepths['W'], 1);
      expect(result.maxDepth, 1);
    });

    /// Depth is measured per hierarchy; the maximum wins.
    test('maxDepth is the deepest of several hierarchies', () {
      final InheritanceResult result = analyzer.analyze('''
class A {}
class B extends A {}
class C extends B {}
class X {}
class Y extends X {}
''');

      expect(result.maxDepth, 2);
    });

    /// `implements` and `with` are not inheritance for this metric.
    test('implements and with clauses do not add depth', () {
      final InheritanceResult result = analyzer.analyze('''
mixin M {}
class I {}
class A implements I with M {}
''');

      expect(result.classDepths['A'], 0);
    });

    /// The returned map must not be mutable by callers.
    test('classDepths is unmodifiable', () {
      final InheritanceResult result = analyzer.analyze('class A {}');

      expect(() => result.classDepths['B'] = 1, throwsUnsupportedError);
    });

    /// Source with syntax errors still produces a result rather than throwing.
    test('does not throw on invalid source', () {
      expect(() => analyzer.analyze('class { extends'), returnsNormally);
    });
  });
}
