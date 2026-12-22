import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../app.dart';
import '../core/theme.dart';
import '../data/store.dart';
import '../share/wishlist_share.dart';
import 'widgets.dart';

/// The other side of the share: someone who was sent a code opens it here,
/// adds what they would like, and gets one message back to send. It needs no
/// account and no connection, and the same screen is what a person who does
/// have the app uses when a list arrives.
class ReplyPage extends StatefulWidget {
  const ReplyPage({super.key});

  @override
  State<ReplyPage> createState() => _ReplyPageState();
}

class _ReplyPageState extends State<ReplyPage> {
  final TextEditingController _code = TextEditingController();
  final TextEditingController _title = TextEditingController();
  final TextEditingController _amount = TextEditingController();
  ShareRecord? _share;
  ShareCodeError? _error;
  final List<ShareItem> _mine = [];
  String? _reply;

  @override
  void dispose() {
    _code.dispose();
    _title.dispose();
    _amount.dispose();
    super.dispose();
  }

  String _errorText(AppController c, ShareCodeError error) {
    final s = c.strings;
    return switch (error) {
      ShareCodeError.tampered => s.t('shareTampered'),
      ShareCodeError.expired => s.t('shareExpiredMsg'),
      ShareCodeError.unreadable => s.t('shareUnreadableMsg'),
      ShareCodeError.isShare => s.t('shareIsShareMsg'),
      ShareCodeError.unknown => s.t('shareUnknown'),
      ShareCodeError.empty => s.t('shareEmptyMsg'),
    };
  }

  void _open() {
    final result = openShareCode(_code.text);
    setState(() {
      _share = result.share;
      _error = result.error;
      _mine.clear();
      _reply = null;
    });
  }

  void _add() {
    final title = _title.text.trim();
    if (title.isEmpty) return;
    final amount = num.tryParse(_amount.text.trim().replaceAll(',', '.'));
    setState(() {
      _mine.add(newReplyItem(title, amount));
      _title.clear();
      _amount.clear();
      _reply = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);
    final share = _share;

    return Scaffold(
      appBar: AppBar(title: Text(s.t('replyTitle'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
        children: [
          Text(s.t('replyIntro'), style: theme.textTheme.bodyMedium),
          const SizedBox(height: 16),
          SectionCard(
            title: s.t('replyOpenTitle'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _code,
                  minLines: 3,
                  maxLines: 6,
                  decoration: InputDecoration(hintText: s.t('replyOpenHint')),
                ),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: _open,
                  child: Text(s.t('replyOpenAction')),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _errorText(c, _error!),
                    style: theme.textTheme.bodyMedium?.copyWith(color: p.primary),
                  ),
                ],
              ],
            ),
          ),
          if (share != null) ...[
            const SizedBox(height: 14),
            SectionCard(
              title: share.person,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (share.occasion.isNotEmpty)
                    Text(
                      c.spec.choiceText(
                          c.spec.record.groupField, share.occasion, c.arabic),
                      style: theme.textTheme.bodyMedium,
                    ),
                  const SizedBox(height: 4),
                  Text(
                    s.t('shareExpires', {
                      'date': formatDate(share.expiresAt, c.arabic),
                    }),
                    style: theme.textTheme.bodySmall?.copyWith(color: p.inkSoft),
                  ),
                  const SizedBox(height: 10),
                  Text(s.t('replyItemsTitle'), style: theme.textTheme.titleMedium),
                  for (final item in share.items)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(item.title,
                                style: theme.textTheme.bodyMedium),
                          ),
                          if (item.amount != null)
                            Text(formatAmount(item.amount!, c.currency),
                                style: theme.textTheme.bodyMedium),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SectionCard(
              title: s.t('replyAddTitle'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _title,
                    decoration: InputDecoration(
                        labelText: s.t('replyAddTitle')),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _amount,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                        labelText: s.t('replyAddAmount')),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _add,
                    child: Text(s.t('replyAddAction')),
                  ),
                  if (_mine.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Text(s.t('replyYourItems'),
                        style: theme.textTheme.titleMedium),
                    for (final item in _mine)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(item.title,
                                  style: theme.textTheme.bodyMedium),
                            ),
                            if (item.amount != null)
                              Text(formatAmount(item.amount!, c.currency),
                                  style: theme.textTheme.bodyMedium),
                          ],
                        ),
                      ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () {
                        if (_mine.isEmpty) return;
                        setState(() {
                          _reply = replyCode(share, _mine);
                        });
                      },
                      child: Text(s.t('replyBuildAction')),
                    ),
                  ],
                ],
              ),
            ),
            if (_reply != null) ...[
              const SizedBox(height: 14),
              SectionCard(
                title: s.t('replyCopyHint', {'person': share.person}),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SelectableText(_reply!, style: theme.textTheme.bodySmall),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final messenger = ScaffoldMessenger.of(context);
                              await Clipboard.setData(
                                  ClipboardData(text: _reply!));
                              if (!mounted) return;
                              messenger.showSnackBar(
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
                                text: _reply!,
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
              ),
            ],
          ],
        ],
      ),
    );
  }
}
