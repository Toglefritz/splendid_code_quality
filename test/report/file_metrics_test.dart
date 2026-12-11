/// Tests for [FileMetrics] health thresholds and overall status.
library;

import 'package:splendid_code_quality/report/report_generator.dart';
import 'package:test/test.dart';

/// Builds a [FileMetrics] whose values are all healthy unless overridden.
FileMetrics metrics({
  int cyclomatic = 1,
  int cognitive = 0,
  int loc = 10,
  double volume = 100,
  int inheritance = 0,
}) {
  return FileMetrics(
    filePath: 'lib/a.dart',
    cyclomaticComplexity: cyclomatic,
    cognitiveComplexity: cognitive,
    linesOfCode: loc,
    halsteadVolume: volume,
    depthOfInheritance: inheritance,
  );
}

/// Runs the [FileMetrics] tests.
void main() {
  group('FileMetrics thresholds', () {
    /// Good up to and including 10, warning up to and including 20, critical above.
    test('cyclomatic complexity', () {
      expect(metrics(cyclomatic: 10).cyclomaticComplexityStatus, 'good');
      expect(metrics(cyclomatic: 11).cyclomaticComplexityStatus, 'warning');
      expect(metrics(cyclomatic: 20).cyclomaticComplexityStatus, 'warning');
      expect(metrics(cyclomatic: 21).cyclomaticComplexityStatus, 'critical');
    });

    /// Good up to and including 15, warning up to and including 25, critical above.
    test('cognitive complexity', () {
      expect(metrics(cognitive: 15).cognitiveComplexityStatus, 'good');
      expect(metrics(cognitive: 16).cognitiveComplexityStatus, 'warning');
      expect(metrics(cognitive: 25).cognitiveComplexityStatus, 'warning');
      expect(metrics(cognitive: 26).cognitiveComplexityStatus, 'critical');
    });

    /// Good up to and including 200, warning up to and including 500, critical above.
    test('lines of code', () {
      expect(metrics(loc: 200).linesOfCodeStatus, 'good');
      expect(metrics(loc: 201).linesOfCodeStatus, 'warning');
      expect(metrics(loc: 500).linesOfCodeStatus, 'warning');
      expect(metrics(loc: 501).linesOfCodeStatus, 'critical');
    });

    /// Good up to and including 1000, warning up to and including 2000, critical above.
    test('Halstead volume', () {
      expect(metrics(volume: 1000).halsteadVolumeStatus, 'good');
      expect(metrics(volume: 1000.5).halsteadVolumeStatus, 'warning');
      expect(metrics(volume: 2000).halsteadVolumeStatus, 'warning');
      expect(metrics(volume: 2000.5).halsteadVolumeStatus, 'critical');
    });

    /// Good up to and including 2, warning up to and including 4, critical above.
    test('depth of inheritance', () {
      expect(metrics(inheritance: 2).depthOfInheritanceStatus, 'good');
      expect(metrics(inheritance: 3).depthOfInheritanceStatus, 'warning');
      expect(metrics(inheritance: 4).depthOfInheritanceStatus, 'warning');
      expect(metrics(inheritance: 5).depthOfInheritanceStatus, 'critical');
    });
  });

  group('FileMetrics.overallStatus', () {
    /// Every metric healthy means a healthy file.
    test('is good when every metric is good', () {
      expect(metrics().overallStatus, 'good');
    });

    /// One warning is enough to downgrade the file.
    test('is warning when the worst metric is a warning', () {
      expect(metrics(loc: 300).overallStatus, 'warning');
    });

    /// One critical metric outweighs warnings and good values.
    test('is critical when any metric is critical', () {
      expect(metrics(cyclomatic: 15, inheritance: 9).overallStatus, 'critical');
    });
  });
}
