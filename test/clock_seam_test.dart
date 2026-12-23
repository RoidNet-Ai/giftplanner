import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// A page that reads DateTime.now() directly cannot be frozen by a test, so any
/// capture of it asserts the day it was run: a countdown moves a day per day, a
/// date column slides, and the frame goes red with no commit to blame. Every
/// read of the wall clock goes through `clock.now()` instead, which is the real
/// time in production and a fixed instant under `withClock` in a test.
///
/// This is the guard that keeps it a rule rather than a convention: a new call
/// site fails here instead of turning up as a frame nobody can explain.
void main() {
  test('lib/ reads the clock through the clock package, never DateTime.now()',
      () {
    final offenders = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      if (entity.readAsStringSync().contains('DateTime.now()')) {
        offenders.add(entity.path);
      }
    }
    expect(offenders, isEmpty,
        reason: 'these files read the wall clock directly: '
            '${offenders.join(', ')}. Use clock.now() and import '
            'package:clock/clock.dart.');
  });
}
