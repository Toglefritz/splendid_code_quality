/// Tests for [ReportGenerator], which analyzes a directory and writes an HTML report.
library;

import 'dart:io';

import 'package:splendid_code_quality/report/report_generator.dart';
import 'package:test/test.dart';

/// Returns the value shown in the overview stat card labelled [label].
String statValue(String html, String label) {
  final RegExpMatch? match = RegExp('$label</div>\\s*<div class="stat-value">([^<]*)</div>').firstMatch(html);
  expect(match, isNotNull, reason: 'stat card "$label" not found');
  return match!.group(1)!;
}

/// Runs the [ReportGenerator] tests.
void main() {
  late Directory input;
  late File output;
  final ReportGenerator generator = ReportGenerator();

  /// Writes [content] to [relativePath] inside the input directory, creating folders as needed.
  void writeSource(String relativePath, String content) {
    File('${input.path}/$relativePath')
      ..createSync(recursive: true)
      ..writeAsStringSync(content);
  }

  /// Generates a report for the input directory and returns its HTML.
  Future<String> generateHtml() async {
    expect(await generator.generate(input.path, output.path), isTrue);
    return output.readAsStringSync();
  }

  setUp(() {
    final Directory temp = Directory.systemTemp.createTempSync('report_generator_test');
    addTearDown(() => temp.deleteSync(recursive: true));
    input = Directory('${temp.path}/input')..createSync();
    output = File('${temp.path}/report.html');
  });

  group('ReportGenerator.generate', () {
    /// A bad path is reported as a failure and nothing is written.
    test('returns false when the directory does not exist', () async {
      final bool result = await generator.generate('${input.path}/missing', output.path);

      expect(result, isFalse);
      expect(output.existsSync(), isFalse);
    });

    /// A directory with no Dart sources has nothing to report on.
    test('returns false when there are no Dart files', () async {
      writeSource('notes.txt', 'not dart');

      final bool result = await generator.generate(input.path, output.path);

      expect(result, isFalse);
      expect(output.existsSync(), isFalse);
    });

    /// A directory with Dart sources produces a complete HTML document.
    test('writes an HTML document', () async {
      writeSource('a.dart', 'void main() {}');

      final String html = await generateHtml();

      expect(html, startsWith('<!DOCTYPE html>'));
      expect(html, contains('<title>Code Quality Report</title>'));
      expect(html, contains('Overview'));
      expect(html, contains('Metrics Summary'));
      expect(html, contains('Top 10 Problem Areas'));
      expect(html, contains('All Files'));
    });

    /// Files in subdirectories are included, and non-Dart files are skipped.
    test('analyzes Dart files recursively and ignores other files', () async {
      writeSource('a.dart', 'void a() {}');
      writeSource('nested/deeper/b.dart', 'void b() {}');
      writeSource('readme.md', '# not code');

      final String html = await generateHtml();

      expect(statValue(html, 'Total Files'), '2');
      expect(html, contains('<strong>a.dart</strong>'));
      expect(html, contains('<strong>b.dart</strong>'));
      expect(html, isNot(contains('readme.md')));
    });

    /// Total lines of code sums only code lines across files.
    test('sums lines of code across files', () async {
      writeSource('a.dart', '// comment\nint a = 1;\n\nint b = 2;');
      writeSource('b.dart', 'int c = 3;');

      final String html = await generateHtml();

      expect(statValue(html, 'Total Lines of Code'), '3');
    });

    /// A file within every threshold is healthy and is not flagged.
    test('reports no issues for healthy files', () async {
      writeSource('a.dart', 'void main() {}');

      final String html = await generateHtml();

      expect(statValue(html, 'Files with Issues'), '0');
      expect(statValue(html, 'Critical Files'), '0');
    });

    /// More than 500 code lines makes a file critical, which also counts it as having issues.
    test('flags a file with too many lines as critical', () async {
      writeSource('big.dart', List<String>.generate(501, (i) => 'int v$i = $i;').join('\n'));
      writeSource('small.dart', 'void main() {}');

      final String html = await generateHtml();

      expect(statValue(html, 'Files with Issues'), '1');
      expect(statValue(html, 'Critical Files'), '1');
      expect(html, contains('LOC: 501'));
    });

    /// A moderately large file is a warning but not critical.
    test('flags a file with a warning-level size as an issue but not critical', () async {
      writeSource('medium.dart', List<String>.generate(250, (i) => 'int v$i = $i;').join('\n'));

      final String html = await generateHtml();

      expect(statValue(html, 'Files with Issues'), '1');
      expect(statValue(html, 'Critical Files'), '0');
    });

    /// The worst file leads the problem list.
    test('lists the worst file first among problem areas', () async {
      writeSource('big.dart', List<String>.generate(501, (i) => 'int v$i = $i;').join('\n'));
      writeSource('medium.dart', List<String>.generate(250, (i) => 'int v$i = $i;').join('\n'));

      final String html = await generateHtml();
      final String hotspots = html.substring(html.indexOf('Top 10 Problem Areas'), html.indexOf('All Files'));

      expect(hotspots.indexOf('big.dart'), greaterThan(-1));
      expect(hotspots.indexOf('medium.dart'), greaterThan(hotspots.indexOf('big.dart')));
    });

    /// Only ten files are shown among the problem areas.
    test('limits the problem list to ten files', () async {
      for (int i = 0; i < 12; i++) {
        writeSource('f$i.dart', 'void main() {}');
      }

      final String html = await generateHtml();
      final String hotspots = html.substring(html.indexOf('Top 10 Problem Areas'), html.indexOf('All Files'));

      expect('hotspot-item'.allMatches(hotspots).length, 10);
    });

    /// The All Files table lists every file, sorted by path.
    test('lists every file in the table sorted by path', () async {
      writeSource('b.dart', 'void b() {}');
      writeSource('a.dart', 'void a() {}');
      writeSource('c.dart', 'void c() {}');

      final String html = await generateHtml();
      final String table = html.substring(html.indexOf('<tbody>'));

      expect('<tr>'.allMatches(table).length, 3);
      expect(table.indexOf('a.dart'), lessThan(table.indexOf('b.dart')));
      expect(table.indexOf('b.dart'), lessThan(table.indexOf('c.dart')));
    });

    /// Each metric card shows the average and maximum across files.
    test('shows average and maximum cyclomatic complexity', () async {
      // Complexity 1 and 3.
      writeSource('a.dart', 'void a() {}');
      writeSource('b.dart', 'void b(int x) { if (x > 0) {} if (x > 1) {} }');

      final String html = await generateHtml();

      expect(html, contains('Cyclomatic Complexity'));
      expect(html, contains('<div class="metric-value">2.0</div>'));
      expect(html, contains('<span>Max: 3</span>'));
    });

    /// Metric cards are classed by health so they can be colored.
    test('classes metric cards by health status', () async {
      writeSource('a.dart', 'void main() {}');

      final String html = await generateHtml();

      expect(html, contains('<div class="metric-card good">'));
    });

    /// The generated file is fully overwritten on each run.
    test('overwrites an existing report', () async {
      output.writeAsStringSync('stale');
      writeSource('a.dart', 'void main() {}');

      final String html = await generateHtml();

      expect(html, isNot(contains('stale')));
    });
  });
}
