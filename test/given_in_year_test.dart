import 'package:flutter_test/flutter_test.dart';

import 'package:giftplanner/core/year_summary.dart';

/// The strip's second figure sits beside the year's spend, so it has to count
/// the same population: the records dated in that year. It counted every gift
/// ever marked given, which made one card answer two questions at once.
void main() {
  final records = <Map<String, dynamic>>[
    {'amount': 2500, 'date': '2026-12-24', 'given': false},
    {'amount': 1600, 'date': '2026-11-20', 'given': true},
    {'amount': 3000, 'date': '2026-12-12', 'given': true},
    {'amount': 1200, 'date': '2027-05-09', 'given': true}, // next year
    {'amount': 800, 'date': '2025-03-01', 'given': true}, // last year
    {'amount': 500, 'given': true}, // no date: not this year's
  ];

  test('the count is the year\'s given records, not every gift ever given', () {
    final count = givenInYear(records,
        year: 2026, dateField: 'date', doneField: 'given');
    expect(count, 2);
  });

  test('another year counts only itself', () {
    expect(
        givenInYear(records, year: 2027, dateField: 'date', doneField: 'given'),
        1);
    expect(
        givenInYear(records, year: 2024, dateField: 'date', doneField: 'given'),
        0);
  });

  test('an app with no done field counts nothing, and does not throw', () {
    expect(
        givenInYear(records, year: 2026, dateField: 'date', doneField: ''),
        0);
  });
}
