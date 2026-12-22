import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../app.dart';
import '../core/theme.dart';
import '../data/store.dart';
import '../share/share_store.dart';
import '../share/wishlist_share.dart';
import 'paywall.dart';
import 'reply_page.dart';
import 'widgets.dart';

/// The owner's side of a shared wishlist: send one list, then decide what
/// arrives back. The screen is deliberately two halves, "yours to send" and
/// "waiting for your yes", because the promise is that nothing lands without
/// the second half.
class SharePage extends StatefulWidget {
  const SharePage({super.key});

  @override
  State<SharePage> createState() => _SharePageState();
}

class _SharePageState extends State<SharePage> {
  final TextEditingController _paste = TextEditingController();
  String? _forShareId;

  @override
  void dispose() {
    _paste.dispose();
    super.dispose();
  }

  /// One row per person and occasion: the lists that exist in the person's own
  /// records, which is what "a wishlist for one occasion" means here.
  List<({String person, String occasion, int count})> _lists(AppController c) {
    final seen = <String>{};
    final lists = <({String person, String occasion, int count})>[];
    for (final record in c.records) {
      final person = '${record[c.spec.record.titleField] ?? ''}'.trim();
      final occasion = '${record[c.spec.record.groupField] ?? ''}'.trim();
      if (person.isEmpty) continue;
      final key = '$person|$occasion';
      if (!seen.add(key)) continue;
      final count = c.records.where((r) {
        return '${r[c.spec.record.titleField] ?? ''}'.trim() == person &&
            '${r[c.spec.record.groupField] ?? ''}'.trim() == occasion;
      }).length;
      lists.add((person: person, occasion: occasion, count: count));
    }
    return lists;
  }

  Future<void> _send(AppController c, String person, String occasion) async {
    final s = c.strings;
    final share = await c.shareListFor(person, occasion);
    if (!mounted) return;
    if (share.items.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.t('shareNoItems'))));
      return;
    }
    final message = shareMessage(
      share,
      arabic: c.arabic,
      occasionLabel: c.spec.choiceText(
          c.spec.record.groupField, occasion, c.arabic),
      price: (value) => formatAmount(value, c.currency, arabic: c.arabic),
    );
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) {
        final theme = Theme.of(sheet);
        final p = Palette.of(c.spec, theme.brightness);
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.t('shareSheetTitle', {'person': person}),
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              Text(
                s.t('shareExpires', {
                  'date': formatDate(share.expiresAt, c.arabic),
                }),
                style: theme.textTheme.bodySmall?.copyWith(color: p.inkSoft),
              ),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 260),
                child: SingleChildScrollView(
                  child: SelectableText(
                    message,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: message));
                        if (!sheet.mounted) return;
                        Navigator.of(sheet).pop();
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(s.t('shareCopied'))),
                        );
                      },
                      icon: const Icon(Icons.copy, size: 20),
                      label: Text(s.t('shareCopy')),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () async {
                        await SharePlus.instance.share(ShareParams(
                          text: message,
                          subject: c.spec.name(c.arabic),
                        ));
                      },
                      icon: const Icon(Icons.send, size: 20),
                      label: Text(s.t('shareSend')),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _checkPaste(AppController c) async {
    final s = c.strings;
    final text = _paste.text.trim();
    if (text.isEmpty) return;
    ShareRecord? target;
    if (!text.contains('$replyPrefix.') && c.shareStore.shares.isNotEmpty) {
      final id = _forShareId ?? c.shareStore.shares.last.id;
      target = c.shareStore.shareById(id);
    }
    final messenger = ScaffoldMessenger.of(context);
    final result = await c.importShareReply(text, share: target);
    if (!mounted) return;
    final message = switch (result.status) {
      ShareImport.added => s.t('shareAddedCount', {'n': '${result.count}'}),
      ShareImport.duplicate => s.t('shareDuplicate'),
      ShareImport.tampered => s.t('shareTampered'),
      ShareImport.expired => s.t('shareExpiredMsg'),
      ShareImport.unknown => c.shareStore.shares.isEmpty
          ? s.t('shareNeedList')
          : s.t('shareUnknown'),
      ShareImport.empty => s.t('shareEmptyMsg'),
      ShareImport.unreadable => s.t('shareUnreadableMsg'),
      ShareImport.isShare => s.t('shareIsShareMsg'),
      ShareImport.nothing => s.t('shareEmptyMsg'),
    };
    messenger.showSnackBar(SnackBar(content: Text(message)));
    if (result.status == ShareImport.added ||
        result.status == ShareImport.duplicate) {
      _paste.clear();
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);
    final lists = _lists(c);
    final pending = c.pendingAdditions;

    return Scaffold(
      appBar: AppBar(title: Text(s.t('shareTitle'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
        children: [
          Text(s.t('shareIntro'), style: theme.textTheme.bodyMedium),
          const SizedBox(height: 18),
          SectionCard(
            title: s.t('shareListsTitle'),
            child: lists.isEmpty
                ? EmptyState(
                    title: s.t('shareListsTitle'),
                    body: s.t('shareListsEmpty'),
                    icon: Icons.card_giftcard_outlined,
                  )
                : Column(
                    children: [
                      for (final list in lists)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(list.person,
                                        style: theme.textTheme.titleMedium),
                                    Text(
                                      [
                                        if (list.occasion.isNotEmpty)
                                          c.spec.choiceText(
                                              c.spec.record.groupField,
                                              list.occasion,
                                              c.arabic),
                                        s.tn('recordsCount', list.count),
                                      ].join(' · '),
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton(
                                onPressed: () =>
                                    _send(c, list.person, list.occasion),
                                child: Text(s.t('shareAction')),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: 14),
          SectionCard(
            title: s.t('sharePendingTitle'),
            child: pending.isEmpty
                ? Text(s.t('sharePendingEmpty'),
                    style: theme.textTheme.bodyMedium)
                : Column(
                    children: [
                      for (final item in pending)
                        _PendingRow(
                          addition: item,
                          onAccept: () async {
                            if (c.atFreeLimit) {
                              await showPaywall(context);
                              return;
                            }
                            final messenger = ScaffoldMessenger.of(context);
                            await c.acceptPending(item);
                            if (!mounted) return;
                            messenger.showSnackBar(
                              SnackBar(content: Text(s.t('shareAccepted'))),
                            );
                          },
                          onDiscard: () async {
                            await c.discardPending(item);
                          },
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: 14),
          SectionCard(
            title: s.t('sharePasteTitle'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (c.shareStore.shares.length > 1)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: DropdownButtonFormField<String>(
                      initialValue: _forShareId ?? c.shareStore.shares.last.id,
                      isExpanded: true,
                      decoration: InputDecoration(labelText: s.t('shareForList')),
                      items: [
                        for (final share in c.shareStore.shares)
                          DropdownMenuItem(
                            value: share.id,
                            child: Text(share.person),
                          ),
                      ],
                      onChanged: (value) =>
                          setState(() => _forShareId = value),
                    ),
                  ),
                TextField(
                  controller: _paste,
                  minLines: 3,
                  maxLines: 6,
                  decoration: InputDecoration(hintText: s.t('sharePasteHint')),
                ),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: () => _checkPaste(c),
                  child: Text(s.t('sharePasteAction')),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          TextButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const ReplyPage()),
            ),
            icon: const Icon(Icons.inbox_outlined, size: 20),
            label: Text(s.t('replyTitle')),
          ),
          const SizedBox(height: 4),
          Text(
            s.t('replyTextHint'),
            style: theme.textTheme.bodySmall?.copyWith(color: p.inkSoft),
          ),
        ],
      ),
    );
  }
}

/// One item waiting for a yes: what it is, what it costs, and how it arrived.
/// The chip is the honest part - a typed line and a signed code are not the
/// same evidence, and the owner should see which one they are looking at.
class _PendingRow extends StatelessWidget {
  const _PendingRow({
    required this.addition,
    required this.onAccept,
    required this.onDiscard,
  });

  final PendingAddition addition;
  final VoidCallback onAccept;
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);
    final amount = addition.amount;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(addition.title, style: theme.textTheme.titleMedium),
              ),
              if (amount != null)
                Text(formatAmount(amount, c.currency),
                    style: theme.textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: 6),
          // Three lines on purpose: the chip and two answers in one row do not
          // fit 320 dp in either language, and a row that overflows pushes the
          // yes off the screen, which is the one control that has to be there.
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Pill(
              text: addition.signed ? s.t('shareFromCode') : s.t('shareFromText'),
              tone: PillTone.quiet,
            ),
          ),
          const SizedBox(height: 2),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 4,
            runSpacing: 4,
            children: [
              TextButton(
                onPressed: onDiscard,
                child: Text(s.t('shareDiscard')),
              ),
              FilledButton(
                onPressed: onAccept,
                style: FilledButton.styleFrom(backgroundColor: p.primary),
                child: Text(s.t('shareAccept')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
