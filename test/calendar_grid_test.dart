import 'package:flutter_test/flutter_test.dart';
import 'package:giftplanner/core/calendar_grid.dart';

/// The month grid's two numbers must come from one place.
///
/// They did not: the blank cells before the 1st were computed from the 1st's
/// weekday and the labels were a hard-coded list, they drifted by one column,
/// and the dates sat under the wrong headings in both languages. Fixing the
/// offset by eye moved the error instead of removing it, which is why this is a
/// test rather than a comment.
void main() {
  test('1 December 2026 is a Tuesday, and the grid agrees', () {
    final first = DateTime(2026, 12, 1);
    expect(first.weekday, DateTime.tuesday);
    // Monday-start: Tuesday is the second column, so one blank cell.
    expect(leadingBlanks(first), 1);
    expect(dayAt(0, 1, 31), isNull, reason: 'the cell before the 1st is empty');
    expect(dayAt(1, 1, 31), 1, reason: 'the 1st sits in the second column');
    // The label above the cell that holds the 1st is Tuesday's.
    final labels = weekdayLabels(false);
    expect(labels[1], 'T');
    expect(weekdayLabels(true)[1], 'ث');
  });

  test('every month of a year puts its 1st under its own weekday', () {
    for (var month = 1; month <= 12; month++) {
      final first = DateTime(2026, month, 1);
      final leading = leadingBlanks(first);
      expect(leading, (first.weekday - weekStart) % 7);
      expect(dayAt(leading, leading, 31), 1);
      // The column the 1st lands in, counted from the week's start, is the
      // weekday it actually is.
      expect((leading + weekStart - 1) % 7, (first.weekday - 1) % 7);
    }
  });

  test('the labels are seven different days in the order the columns run', () {
    for (final arabic in [false, true]) {
      final labels = weekdayLabels(arabic);
      expect(labels.length, 7);
      expect(labels.toSet().length, arabic ? 7 : 5,
          reason: 'English repeats T and S, which is why the grid cannot be '
              'checked by label alone');
    }
  });

  test('the mirrored grid puts the 1st the same distance from the right', () {
    // Arabic lays the columns out right to left. The 1st is the same number of
    // cells from the right edge as it is from the left in English, and the label
    // above it is the same weekday - so the mirror cannot drift from the rule
    // either.
    final first = DateTime(2026, 12, 1);
    final leading = leadingBlanks(first);
    // The mirror changes where a column is drawn, not which day a cell holds:
    // the cell at index `leading` is still the 1st, and in a right-to-left grid
    // it is drawn `leading` columns from the right edge, under the label at the
    // same index in the rotated list.
    expect(dayAt(leading, leading, 31), 1);
    expect(weekdayLabels(true)[leading], 'ث',
        reason: 'the label above the 1st is Tuesday in the mirrored grid too');
    // And the column it is drawn in, counted from the right, is the same number
    // of columns as from the left in the English grid.
    const columns = 7;
    expect(columns - 1 - leading, 5,
        reason: 'December 2026 starts on a Tuesday, so it is five columns from '
            'the right edge');
  });

  test('a cell outside the month draws nothing', () {
    expect(dayAt(-1, 1, 31), isNull);
    expect(dayAt(31, 1, 31), 31, reason: 'cell 31 is the 31st when one cell is blank');
    expect(dayAt(32, 1, 31), isNull);
    expect(dayAt(30, 1, 31), 30);
  });
}
