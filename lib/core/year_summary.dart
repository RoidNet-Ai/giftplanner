import '../data/store.dart';

/// What one year actually cost, grouped by what it was spent on. The point is
/// that every figure can be rebuilt from the rows on the screen: the parts are
/// the records themselves, and the total is their sum in one pass.
class YearSummary {
  const YearSummary({
    required this.year,
    required this.parts,
    required this.total,
    required this.counted,
    required this.withoutCost,
  });

  final int year;

  /// Category id to the money spent on it this year, in the order the app
  /// shows it (largest first, so the biggest cost is the first line).
  final List<MapEntry<String, num>> parts;
  final num total;
  final int counted;
  final int withoutCost;
}

/// One pass over one set. A record counts if it has a cost and its date falls in
/// the year asked for; a record with no cost is counted separately rather than
/// treated as zero, so the total never quietly claims to cover everything.
YearSummary yearSummary(
  List<Map<String, dynamic>> records, {
  required int year,
  required String dateField,
  String amountField = 'amount',
  String kindField = 'kind',
}) {
  final byKind = <String, num>{};
  var total = 0.0;
  var counted = 0;
  var withoutCost = 0;
  for (final r in records) {
    final d = parseDate(r[dateField]);
    if (d == null || d.year != year) continue;
    final amount = r[amountField];
    if (amount is! num || amount <= 0) {
      withoutCost++;
      continue;
    }
    final kind = '${r[kindField] ?? 'other'}';
    byKind[kind] = (byKind[kind] ?? 0) + amount;
    total += amount;
    counted++;
  }
  final parts = byKind.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  return YearSummary(
    year: year,
    parts: parts,
    total: total,
    counted: counted,
    withoutCost: withoutCost,
  );
}


/// How many of one year's records are marked given. The strip prints this next
/// to the year's spend, so it counts the same population: the records dated in
/// that year. Counting every gift ever given put a second, wider population in
/// a card whose other figures are all this year's, and the two numbers then
/// answered different questions without saying so.
int givenInYear(
  List<Map<String, dynamic>> records, {
  required int year,
  required String dateField,
  required String doneField,
}) {
  if (doneField.isEmpty) return 0;
  var count = 0;
  for (final r in records) {
    final d = parseDate(r[dateField]);
    if (d == null || d.year != year) continue;
    if (r[doneField] == true) count++;
  }
  return count;
}
