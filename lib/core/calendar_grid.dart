/// The month grid's two numbers, derived from one constant so they cannot
/// disagree.
///
/// The blank cells before the 1st and the weekday labels above them were once
/// computed in two places, and they drifted: the dates sat one column right of
/// their own headings, in both languages, and fixing the offset by eye moved the
/// error rather than removing it. Everything here comes from [weekStart].
library;

/// The day a week starts on, in DateTime's own numbering (Monday is 1).
const int weekStart = DateTime.monday;

/// How many blank cells sit before the 1st of a month.
int leadingBlanks(DateTime firstOfMonth) =>
    (firstOfMonth.weekday - weekStart) % 7;

/// The seven column labels, in the order the columns are drawn.
///
/// A label is the first letter of the day's name, which is how a month grid is
/// read in both languages: Arabic's day names begin with seven different
/// letters, so one letter is enough and two would crowd a narrow column.
List<String> weekdayLabels(bool arabic) {
  const en = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  const ar = ['ن', 'ث', 'ر', 'خ', 'ج', 'س', 'ح'];
  final all = arabic ? ar : en;
  // all[0] is Monday; rotate so the first column is weekStart's own day.
  final shift = weekStart - DateTime.monday;
  return [for (var i = 0; i < 7; i++) all[(i + shift) % 7]];
}

/// The day number a cell shows, or null for a cell outside the month.
int? dayAt(int cell, int leading, int daysInMonth) {
  final day = cell - leading + 1;
  return (day < 1 || day > daysInMonth) ? null : day;
}
