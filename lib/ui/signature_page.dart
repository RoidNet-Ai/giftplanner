import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../core/l10n.dart';
import '../core/theme.dart';
import '../core/year_summary.dart';
import '../data/store.dart';
import '../ui/record_editor.dart';
import '../ui/widgets.dart';

/// The label the app already uses for an occasion, from the spec's own choice
/// field, so the comparison never invents a second name for it.
String _occasionLabel(AppController c, String id) {
  for (final f in c.spec.fields) {
    if (f.id != 'occasion') continue;
    for (final o in f.options) {
      if (o.id == id) return o.label(c.arabic);
    }
  }
  if (id.isEmpty) return c.strings.t('occasionUnset');
  return id;
}

/// The year strip: twelve months, the occasions marked and the money each
/// month takes, so the expensive month is visible in September.
class SignaturePage extends StatelessWidget {
  const SignaturePage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);
    final arabic = c.arabic;
    final year = clock.now().year;

    final perMonth = List<num>.filled(12, 0);
    final counts = List<int>.filled(12, 0);
    for (final r in c.records) {
      final d = parseDate(r[c.spec.record.dateField]);
      if (d == null || d.year != year) continue;
      perMonth[d.month - 1] = perMonth[d.month - 1] + c.amountOf(r);
      counts[d.month - 1] = counts[d.month - 1] + 1;
    }
    final maxMonth = perMonth.fold<num>(0, (a, b) => b > a ? b : a);
    final yearTotal = perMonth.fold<num>(0, (a, b) => a + b);
    // The same year the figure beside it counts: a gift given in another year
    // belongs to that year's strip, not this one's.
    final given = givenInYear(
      c.records,
      year: year,
      dateField: c.spec.record.dateField,
      doneField: c.spec.record.doneField,
    );

    // Planned against spent, by occasion: the one comparison a person makes
    // alone, without a shared list. One pass over the year's records.
    // Every record in the year lands in a bucket. A record with no occasion
    // used to be skipped, which made its plan and its spend vanish from a card
    // that claims to total the year, and a record with spend but no plan used
    // to sit outside the spent figure while the strip above counted it.
    final plannedBy = <String, num>{};
    final spentBy = <String, num>{};
    var plannedTotal = 0.0;
    var spentTotal = 0.0;
    for (final r in c.records) {
      final dd = parseDate(r[c.spec.record.dateField]);
      if (dd == null || dd.year != year) continue;
      final occasion = '${r['occasion'] ?? ''}'.trim();
      // A sign does not decide whether a record counts. A refund entered as a
      // negative amount is money the year did not keep, and the strip above
      // already subtracts it; dropping it here made the two spent figures on
      // this screen disagree again, for a record the seed does not contain.
      final planned = r['budget'];
      if (planned is num && planned != 0) {
        plannedBy[occasion] = (plannedBy[occasion] ?? 0) + planned;
        plannedTotal += planned;
      }
      final spent = c.amountOf(r);
      if (spent != 0) {
        spentBy[occasion] = (spentBy[occasion] ?? 0) + spent;
        spentTotal += spent;
      }
    }
    final occasions = (<String>{...plannedBy.keys, ...spentBy.keys})
        .map((k) => MapEntry(k, plannedBy[k] ?? 0))
        .toList()
      ..sort((a, b) {
        final byPlan = b.value.compareTo(a.value);
        return byPlan != 0
            ? byPlan
            : (spentBy[b.key] ?? 0).compareTo(spentBy[a.key] ?? 0);
      });
    // The card's Spent is the same quantity as the strip's: every record in
    // the year, whatever its occasion.
    final spentOnPlanned = spentTotal;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const RecordEditorPage()),
        ),
        icon: const Icon(Icons.add),
        label: Text(s.t('addRecord')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 160),
        children: [
          PageHeader(
            kicker: c.spec.name(arabic),
            title: s.t('yearStrip'),
            trailing: TextButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const PeoplePage()),
              ),
              icon: const Icon(Icons.people_outline, size: 18),
              label: Text(s.t('people')),
            ),
          ),
          const SizedBox(height: 6),
          Text(s.t('yearStripBody'), style: theme.textTheme.bodyMedium),
          const SizedBox(height: 16),
          SectionCard(
            child: Row(
              children: [
                Expanded(
                  child: Figure(
                    value: formatAmount(yearTotal, c.currency),
                    label: s.t('thisYearSpend'),
                    size: 26,
                  ),
                ),
                Expanded(
                  child: Figure(
                    value: '$given',
                    label: s.t('givenCount'),
                    size: 26,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.t('plannedVsSpent'), style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
                if (occasions.isEmpty)
                  Text(s.t('plannedNone'), style: theme.textTheme.bodyMedium)
                else ...[
                  Row(
                    children: [
                      Expanded(
                        child: Figure(
                          value: formatAmount(plannedTotal, c.currency),
                          label: s.t('planned'),
                          size: 24,
                        ),
                      ),
                      Expanded(
                        child: Figure(
                          value: formatAmount(spentOnPlanned, c.currency),
                          label: s.t('spent'),
                          size: 24,
                        ),
                      ),
                      Expanded(
                        child: Figure(
                          value: (plannedTotal - spentOnPlanned) < 0
                              ? bidiIsolated(
                                  '-${formatAmount(spentOnPlanned - plannedTotal, c.currency)}')
                              : formatAmount(plannedTotal - spentOnPlanned, c.currency),
                          label: s.t('leftToSpend'),
                          size: 24,
                          color: plannedTotal - spentOnPlanned < 0 ? p.accent : p.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (final e in occasions.take(5))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          // Two amounts and a label on one line: at 320 dp in
                          // Arabic the label and the pair together are wider
                          // than the card, so each side gives way instead of
                          // the row running off it. The amounts keep the
                          // larger share.
                          Expanded(
                            flex: 2,
                            child: Text(
                              _occasionLabel(c, e.key),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            flex: 3,
                            child: Text(
                              '${formatAmount(e.value, c.currency)} / '
                              '${formatAmount(spentBy[e.key] ?? 0, c.currency)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.end,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 4),
                  // The sum, from the rows above it.
                  Text(
                    // A count, not three named terms. Three of seven could
                    // never add up to the total, and a line that asserts a sum
                    // its own terms do not make is worse than no line.
                    s
                        .tn('plannedAcross', occasions.length)
                        .replaceAll('{total}', formatAmount(plannedTotal, c.currency)),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          SectionCard(
            child: SizedBox(
              height: 150,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var m = 0; m < 12; m++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              counts[m] == 0 ? '' : '${counts[m]}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 9,
                                color: p.inkSoft,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Container(
                              // A month can net below zero when a refund is
                              // recorded. The bar has no height for a negative
                              // amount and Flutter refuses a negative box, so a
                              // month below zero draws at the floor instead.
                              height: maxMonth <= 0
                                  ? 4
                                  : 6 +
                                      (perMonth[m] / maxMonth)
                                              .clamp(0.0, 1.0)
                                              .toDouble() *
                                          88,
                              decoration: BoxDecoration(
                                color: counts[m] == 0 ? p.cardDeep : p.primary,
                                borderRadius: BorderRadius.circular(5),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              s.t('monthInitial').split(',')[m],
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: p.inkSoft,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(s.t('nextOccasions'), style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          SectionCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Column(
              children: [
                for (final r in c.upcoming(days: 120).take(6))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.card_giftcard, color: p.accent),
                    title: Text('${r[c.spec.record.titleField] ?? ''}'),
                    subtitle: Text(
                      '${r['idea'] ?? ''} · ${formatDate(parseDate(r[c.spec.record.dateField])!, arabic)}',
                    ),
                    trailing: Text(
                      formatAmount(c.amountOf(r), c.currency),
                      style: theme.textTheme.bodyMedium,
                    ),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => RecordEditorPage(record: r),
                      ),
                    ),
                  ),
                if (c.upcoming(days: 120).isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(s.t('nothingComing'),
                        style: theme.textTheme.bodyMedium),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}


/// One card per person: the next occasion, how many days are left, what is
/// planned, and what is already bought. This is the list you actually shop
/// from, and it is the part a year chart cannot do.
class PeoplePage extends StatelessWidget {
  const PeoplePage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);
    final arabic = c.arabic;
    final today = clock.now();
    final start = DateTime(today.year, today.month, today.day);

    final byPerson = <String, List<Map<String, dynamic>>>{};
    for (final r in c.records) {
      final name = '${r[c.spec.record.titleField] ?? ''}'.trim();
      if (name.isEmpty) continue;
      byPerson.putIfAbsent(name, () => []).add(r);
    }
    final people = byPerson.keys.toList()
      ..sort((a, b) {
        DateTime? nextOf(String name) {
          DateTime? best;
          for (final r in byPerson[name]!) {
            final d = parseDate(r[c.spec.record.dateField]);
            if (d == null) continue;
            if (d.isBefore(start)) continue;
            if (best == null || d.isBefore(best)) best = d;
          }
          return best;
        }

        final da = nextOf(a);
        final db = nextOf(b);
        if (da == null && db == null) return a.compareTo(b);
        if (da == null) return 1;
        if (db == null) return -1;
        return da.compareTo(db);
      });

    return Scaffold(
      appBar: AppBar(title: Text(s.t('peopleTitle'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          Text(s.t('peopleBody'), style: theme.textTheme.bodyMedium),
          const SizedBox(height: 14),
          if (people.isEmpty)
            SectionCard(
              child: EmptyState(
                title: s.t('homeEmptyTitle'),
                body: s.t('homeEmptyBody'),
                icon: Icons.people_outline,
              ),
            )
          else
            for (final name in people) ...[
              Builder(
                builder: (context) {
                  final rows = byPerson[name]!;
                  DateTime? next;
                  num budget = 0;
                  var bought = 0;
                  var ideas = 0;
                  for (final r in rows) {
                    final d = parseDate(r[c.spec.record.dateField]);
                    if (d != null && !d.isBefore(start)) {
                      if (next == null || d.isBefore(next)) next = d;
                    }
                    budget += c.amountOf(r);
                    if (r['bought'] == true) bought++;
                    if ('${r['idea'] ?? ''}'.trim().isNotEmpty && !c.isDone(r)) ideas++;
                  }
                  final days = next?.difference(start).inDays;
                  return SectionCard(
                    child: InkWell(
                      onTap: () {
                        showModalBottomSheet<void>(
                          context: context,
                          showDragHandle: true,
                          builder: (context) => SafeArea(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                                  child: Text(name,
                                      style: theme.textTheme.titleLarge),
                                ),
                                for (final r in rows)
                                  ListTile(
                                    title: Text(
                                      '${r['idea'] ?? s.t('noIdeaYet')}',
                                    ),
                                    subtitle: Text(
                                      '${formatDate(parseDate(r[c.spec.record.dateField]) ?? start, arabic)} · ${formatAmount(c.amountOf(r), c.currency)}',
                                    ),
                                    trailing: Icon(
                                      r['given'] == true
                                          ? Icons.check_circle
                                          : (r['bought'] == true
                                              ? Icons.shopping_bag_outlined
                                              : Icons.lightbulb_outline),
                                      color: r['given'] == true
                                          ? p.primary
                                          : (r['bought'] == true ? p.accent : p.inkSoft),
                                    ),
                                    onTap: () {
                                      Navigator.of(context).pop();
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) => RecordEditorPage(record: r),
                                        ),
                                      );
                                    },
                                  ),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                                  child: OutlinedButton(
                                    onPressed: () => Navigator.of(context).pop(),
                                    child: Text(s.t('close')),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(name,
                                    style: theme.textTheme.titleLarge),
                              ),
                              Pill(
                                text: days == null
                                    ? s.t('noDate')
                                    // One day is not "In 1 days". The chip
                                    // reads tomorrow, the same word the record
                                    // tile uses for the same distance, and the
                                    // plural only starts at two.
                                    : (days == 0
                                        ? s.t('today')
                                        : (days == 1
                                            ? s.t('tomorrow')
                                            : s.t('dueIn', {'n': '$days'}))),
                                tone: days != null && days <= 14
                                    ? PillTone.accent
                                    : PillTone.quiet,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            s.t('personLine', {
                              'bought': '$bought',
                              'total': '${rows.length}',
                              'budget': formatAmount(budget, c.currency),
                            }),
                            style: theme.textTheme.bodyMedium,
                          ),
                          if (ideas > 0) ...[
                            const SizedBox(height: 2),
                            Text(
                              s.tn('ideasCount', ideas),
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}
