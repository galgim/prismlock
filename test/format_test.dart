import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Formatting drifts when `dart format` is only ever pointed at the file being
// edited. By the time it gets run across the whole tree it has a handful of
// files to fix, several of them about to ride into a commit that has nothing to
// do with them — unrelated churn in a diff is the cost, paid by whoever reads
// the diff later.
//
// List every directory that holds Dart files; add new ones (integration_test)
// here when they appear.
void main() {
  const dirs = ['lib', 'test'];

  test('every Dart file is dart format clean', () {
    final ProcessResult result;
    try {
      // --output=none writes nothing; --set-exit-if-changed is what turns
      // "would have reformatted" into a non-zero exit.
      result = Process.runSync('dart', [
        'format',
        '--output=none',
        '--set-exit-if-changed',
        ...dirs,
      ]);
    } on ProcessException catch (e) {
      // Loud rather than skipped. A check that quietly does not run is worse
      // than one that is missing, because the suite goes on reporting green.
      fail('could not run dart: ${e.message}. Is the Dart SDK on PATH?');
    }

    expect(
      result.exitCode,
      0,
      reason:
          'These files are not formatted:\n${result.stdout}\n'
          'Fix them with: dart format ${dirs.join(' ')}',
    );
  });
}
