import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../data/store.dart';
import 'widgets.dart';

/// What is still to be bought, in the order it falls due.
///
/// The list is everything, searchable and complete. This is the part of it you
/// take into a shop: only the gifts that are not given yet, soonest first, with
/// a box to tick the moment one is bought. Ticking writes the same "given" field
/// the list writes, so a gift bought here is bought everywhere - there is no
/// second state to keep in step.
class ShoppingPage extends StatelessWidget {
  const ShoppingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final arabic = c.arabic;
    final now = clock.now();
    final dateField = c.spec.record.dateField;
    final titleField = c.spec.record.titleField;
    final doneField = c.spec.record.doneField;

    final open = c.records.where((r) => !c.isDone(r)).toList()
      ..sort((a, b) {
        final da = parseDate(a[dateField]);
        final db = parseDate(b[dateField]);
        if (da == null && db == null) return 0;
        if (da == null) return 1;
        if (db == null) return -1;
        return da.compareTo(db);
      });

    final thisMonth = open.where((r) {
      final d = parseDate(r[dateField]);
      return d != null && d.year == now.year && d.month == now.month;
    }).fold<num>(0, (sum, r) => sum + c.amountOf(r));
    final total = open.fold<num>(0, (sum, r) => sum + c.amountOf(r));

    // Grouped by the month they fall due, with the undated ones last: a date
    // that has not been given is still something to buy, and hiding it would
    // be the one way to make a shopping list lie.
    final groups = <String, List<Map<String, dynamic>>>{};
    for (final r in open) {
      final d = parseDate(r[dateField]);
      final key = d == null ? s.t('shopNoDate') : formatMonth(d.month, arabic);
      groups.putIfAbsent(key, () => []).add(r);
    }

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
        children: [
          PageHeader(
            kicker: s.t('tabRecords'),
            title: s.t('shopTitle'),
            subtitle: s.t('shopIntro'),
          ),
          const SizedBox(height: 16),
          SectionCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(formatAmount(thisMonth, c.currency, arabic: arabic),
                          style: theme.textTheme.headlineSmall),
                      const SizedBox(height: 2),
                      Text(s.t('shopThisMonth'), style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(formatAmount(total, c.currency, arabic: arabic),
                          style: theme.textTheme.headlineSmall),
                      const SizedBox(height: 2),
                      Text(s.t('shopAll'), style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (open.isEmpty)
            SectionCard(child: Text(s.t('shopNothing'), style: theme.textTheme.bodyMedium))
          else
            for (final entry in groups.entries) ...[
              const SizedBox(height: 12),
              Text(entry.key, style: theme.textTheme.labelLarge),
              const SizedBox(height: 6),
              SectionCard(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    for (final r in entry.value)
                      CheckboxListTile(
                        value: false,
                        onChanged: (_) async {
                          final copy = Map<String, dynamic>.from(r);
                          copy[doneField] = true;
                          await c.saveRecord(copy);
                        },
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text('${r[titleField] ?? ''}', style: theme.textTheme.bodyLarge),
                        // Storage keeps the option id, the screen gets the
                        // label: printing the id put "holiday" and "eid" in
                        // English under Arabic names on an Arabic page.
                        subtitle: Text(
                          c.spec.choiceText(
                            c.spec.record.groupField,
                            '${r[c.spec.record.groupField] ?? ''}',
                            arabic,
                          ),
                          style: theme.textTheme.bodySmall,
                        ),
                        secondary: Text(
                          formatAmount(c.amountOf(r), c.currency, arabic: arabic),
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                  ],
                ),
              ),
            ],
        ],
      ),
    );
  }
}
