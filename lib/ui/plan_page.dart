import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../core/theme.dart';
import '../data/store.dart';
import 'widgets.dart';

/// What the year costs, and what it asks of each month.
///
/// The list says what each gift costs. This page answers the question a budget
/// is actually for: of what is still to buy, how much has to be set aside each
/// month between now and December. It reads the same records and stores nothing
/// of its own - a plan that kept its own numbers would drift from the gifts the
/// moment one was edited.
class PlanPage extends StatelessWidget {
  const PlanPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);
    final arabic = c.arabic;
    final now = clock.now();
    final dateField = c.spec.record.dateField;

    // One pass, bucketed by month, over the gifts of the current year. A gift
    // with no date cannot be planned for, so it is counted apart rather than
    // silently dropped.
    final perMonth = List<num>.filled(12, 0);
    final countPerMonth = List<int>.filled(12, 0);
    num yearTotal = 0;
    num given = 0;
    num remaining = 0;
    var undated = 0;
    var remainingCount = 0;
    for (final r in c.records) {
      final d = parseDate(r[dateField]);
      final amount = c.amountOf(r);
      if (d == null) {
        undated++;
        continue;
      }
      if (d.year != now.year) continue;
      yearTotal += amount;
      perMonth[d.month - 1] += amount;
      countPerMonth[d.month - 1] += 1;
      if (c.isDone(r)) {
        given += amount;
      } else {
        remaining += amount;
        remainingCount++;
      }
    }
    final monthsLeft = 12 - now.month + 1;
    final perMonthNeeded = monthsLeft > 0 ? remaining / monthsLeft : remaining;
    final share = yearTotal == 0 ? 0.0 : (given / yearTotal).toDouble();

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
        children: [
          PageHeader(
            kicker: s.t('tabRecords'),
            title: s.t('planTitle'),
            subtitle: s.t('planIntro'),
          ),
          const SizedBox(height: 16),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.t('planSetAside'), style: theme.textTheme.labelLarge),
                const SizedBox(height: 6),
                Text(
                  formatAmount(perMonthNeeded, c.currency, arabic: arabic),
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  // The counted noun is months, not gifts: passing the gift
                  // count printed "7 months left" on a December page where one
                  // month is left, and made the monthly figure look wrong.
                  s.tn('planPerMonthFor', monthsLeft, {'gifts': s.tn('planGifts', remainingCount)}),
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 14),
                ProgressLine(value: share),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _stat(theme, s.t('planGiven'), formatAmount(given, c.currency, arabic: arabic), p)),
                    Expanded(child: _stat(theme, s.t('planLeft'), formatAmount(remaining, c.currency, arabic: arabic), p)),
                    Expanded(child: _stat(theme, s.t('planYear'), formatAmount(yearTotal, c.currency, arabic: arabic), p)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SectionCard(
            title: s.t('planByMonth'),
            child: Column(
              children: [
                for (var m = 0; m < 12; m++)
                  if (countPerMonth[m] > 0 || m >= now.month - 1)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          // Wide enough for the longest month name in either
                          // language and never wrapped: a narrow column broke
                          // "ديسمبر" and left a lone "ر" on the next line.
                          SizedBox(
                            width: 96,
                            child: Text(
                              formatMonth(m + 1, arabic),
                              style: theme.textTheme.bodyMedium,
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.visible,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              countPerMonth[m] == 0
                                  ? s.t('planNothingDue')
                                  : s.tn('planGifts', countPerMonth[m]),
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                          Text(
                            formatAmount(perMonth[m], c.currency, arabic: arabic),
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
              ],
            ),
          ),
          if (undated > 0) ...[
            const SizedBox(height: 12),
            Text(
              s.tn('planUndated', undated),
              style: theme.textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }

  Widget _stat(ThemeData theme, String label, String value, Palette p) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: theme.textTheme.titleMedium),
          const SizedBox(height: 2),
          Text(label, style: theme.textTheme.bodySmall),
        ],
      );
}
