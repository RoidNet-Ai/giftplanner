import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../core/theme.dart';
import '../data/store.dart';
import 'widgets.dart';

/// Candidates, not commitments.
///
/// An idea is something worth remembering that nobody has decided to buy. It is
/// kept in its own list so it cannot touch a total, and it becomes a gift only
/// when someone promotes it - at which point it is a real record and appears on
/// the list, the calendar, the plan and the shopping list at once.
class IdeasPage extends StatelessWidget {
  const IdeasPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);
    final arabic = c.arabic;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _add(context),
        icon: const Icon(Icons.lightbulb_outline),
        label: Text(s.t('ideaAdd')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 96),
        children: [
          PageHeader(
            kicker: s.t('tabRecords'),
            title: s.t('ideasTitle'),
            subtitle: s.t('ideasIntro'),
          ),
          const SizedBox(height: 16),
          if (c.ideas.isEmpty)
            SectionCard(child: Text(s.t('ideasEmpty'), style: theme.textTheme.bodyMedium))
          else
            for (final idea in c.ideas)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text('${idea['title'] ?? ''}', style: theme.textTheme.titleMedium),
                          ),
                          if ((idea['amount'] ?? 0) is num && (idea['amount'] as num) > 0)
                            Text(
                              formatAmount(idea['amount'] as num, c.currency, arabic: arabic),
                              style: theme.textTheme.bodyMedium,
                            ),
                        ],
                      ),
                      if ('${idea['person'] ?? ''}'.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text('${idea['person']}', style: theme.textTheme.bodySmall),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          TextButton.icon(
                            onPressed: () => c.promoteIdea('${idea['id']}'),
                            icon: const Icon(Icons.card_giftcard, size: 18),
                            label: Text(s.t('ideaPromote')),
                          ),
                          const SizedBox(width: 4),
                          TextButton.icon(
                            onPressed: () => c.deleteIdea('${idea['id']}'),
                            icon: Icon(Icons.delete_outline, size: 18, color: p.inkSoft),
                            label: Text(s.t('ideaDrop')),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Future<void> _add(BuildContext context) async {
    final c = AppScope.of(context);
    final s = c.strings;
    final title = TextEditingController();
    final person = TextEditingController();
    final amount = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.t('ideaAdd')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: title, decoration: InputDecoration(labelText: s.t('ideaWhat'))),
            const SizedBox(height: 8),
            TextField(controller: person, decoration: InputDecoration(labelText: s.t('ideaWho'))),
            const SizedBox(height: 8),
            TextField(
              controller: amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: s.t('ideaRough')),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(s.t('cancel'))),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text(s.t('save'))),
        ],
      ),
    );
    if (ok != true || title.text.trim().isEmpty) return;
    await c.addIdea({
      'id': 'idea-${clock.now().microsecondsSinceEpoch}',
      'title': title.text.trim(),
      'person': person.text.trim(),
      'amount': num.tryParse(amount.text.trim()) ?? 0,
    });
  }
}
