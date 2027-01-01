import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../core/theme.dart';
import '../core/calendar_grid.dart';
import '../data/store.dart';
import 'widgets.dart';

/// The month, with the gifts that fall on each day.
///
/// This is a page of its own rather than a second view of the records list,
/// because it answers a different question. The list answers "what have I
/// got"; the calendar answers "what is coming, and on which day", which is the
/// question the app exists for - a gift is forgotten, not unbought. It reads
/// the same records, so a gift entered on the list appears here on its date
/// without anything being entered twice.
class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  late DateTime _month;
  DateTime? _selected;

  @override
  void initState() {
    super.initState();
    final now = clock.now();
    _month = DateTime(now.year, now.month);
  }

  void _step(int months) {
    setState(() {
      _month = DateTime(_month.year, _month.month + months);
      _selected = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);
    final arabic = c.arabic;
    final dateField = c.spec.record.dateField;
    final titleField = c.spec.record.titleField;

    // One pass over the records, keyed by the day they fall on. A gift with no
    // date is not on the calendar; it stays on the list where it can be given
    // the date that puts it here.
    final byDay = <String, List<Map<String, dynamic>>>{};
    for (final r in c.records) {
      final d = parseDate(r[dateField]);
      if (d == null) continue;
      final key = isoDate(DateTime(d.year, d.month, d.day));
      byDay.putIfAbsent(key, () => []).add(r);
    }

    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    // Both numbers come from the same constant, so the blank cells and the
    // labels above them cannot disagree.
    final leading = leadingBlanks(DateTime(_month.year, _month.month, 1));
    // Counted in gifts, not in money: the line under the grid says how many are
    // due this month, and passing the month's total through a counted string
    // printed "402 gifts due this month" on a month with eleven.
    var monthCount = 0;
    for (final entry in byDay.entries) {
      final d = parseDate(entry.key);
      if (d != null && d.year == _month.year && d.month == _month.month) {
        monthCount += entry.value.length;
      }
    }

    final selectedKey = _selected == null ? null : isoDate(_selected!);
    final selected = selectedKey == null ? const <Map<String, dynamic>>[] : (byDay[selectedKey] ?? const []);

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
        children: [
          PageHeader(
            kicker: s.t('tabRecords'),
            title: s.t('calendarTitle'),
            subtitle: s.t('calendarIntro'),
          ),
          const SizedBox(height: 16),
          SectionCard(
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => _step(-1),
                      icon: const Icon(Icons.chevron_left),
                      tooltip: s.t('calendarPrev'),
                    ),
                    Expanded(
                      child: Text(
                        '${formatMonth(_month.month, arabic)} ${_month.year}',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    IconButton(
                      onPressed: () => _step(1),
                      icon: const Icon(Icons.chevron_right),
                      tooltip: s.t('calendarNext'),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                // The grid is laid out left to right in both languages, the way a
                // month grid is read: the leading blank cells put the 1st under
                // its own weekday. A right-to-left Row moved the blanks to the
                // other end, so the Arabic dates sat under the wrong headings.
                // Mirrored in Arabic: the week starts at the right, the labels
                // rotate with it and the blank cells follow the same rule from
                // the other end. An Arabic page whose prose runs right to left
                // and whose calendar runs left to right reads as a translation.
                Directionality(
                  textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          for (final label in weekdayLabels(arabic))
                            Expanded(
                              child: Text(
                                label,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.labelSmall,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      for (var week = 0; week < ((leading + daysInMonth + 6) ~/ 7); week++)
                        Row(
                          children: [
                            for (var slot = 0; slot < 7; slot++)
                              // +1 because the day number is 1-based: without it the 1st landed in
                              // the second cell of its week and every date sat one
                              // column right of its weekday, in both languages.
                              Expanded(child: _cell(dayAt(week * 7 + slot, leading, daysInMonth), daysInMonth, byDay, p, theme)),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            s.tn('giftsThisMonth', monthCount),
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SectionCard(
            title: _selected == null
                ? s.t('calendarPickDay')
                : formatDate(_selected!, arabic),
            child: selected.isEmpty
                ? Text(
                    _selected == null ? s.t('calendarPickDayHint') : s.t('calendarEmptyDay'),
                    style: theme.textTheme.bodyMedium,
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final r in selected)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Icon(
                                c.isDone(r) ? Icons.check_circle : Icons.card_giftcard,
                                size: 18,
                                color: c.isDone(r) ? p.accent : p.inkSoft,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  '${r[titleField] ?? ''}',
                                  style: theme.textTheme.bodyLarge,
                                ),
                              ),
                              Text(
                                formatAmount(c.amountOf(r), c.currency, arabic: arabic),
                                style: theme.textTheme.bodyLarge,
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _cell(int? day, int daysInMonth, Map<String, List<Map<String, dynamic>>> byDay, Palette p, ThemeData theme) {
    if (day == null) return const SizedBox(height: 44);
    final key = isoDate(DateTime(_month.year, _month.month, day));
    final gifts = byDay[key] ?? const <Map<String, dynamic>>[];
    final picked = _selected != null && isoDate(_selected!) == key;
    return InkWell(
      onTap: gifts.isEmpty ? null : () => setState(() => _selected = DateTime(_month.year, _month.month, day)),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: 44,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: picked ? p.cardDeep : null,
          borderRadius: BorderRadius.circular(10),
          border: picked ? Border.all(color: p.accent, width: 1.5) : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('$day', style: theme.textTheme.bodyMedium),
            const SizedBox(height: 2),
            if (gifts.isNotEmpty)
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle),
              )
            else
              const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }

}
