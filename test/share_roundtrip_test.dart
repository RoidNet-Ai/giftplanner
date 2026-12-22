import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:giftplanner/app.dart';
import 'package:giftplanner/core/theme.dart';
import 'package:giftplanner/data/spec.dart';
import 'package:giftplanner/data/store.dart';
import 'package:giftplanner/share/share_store.dart';
import 'package:giftplanner/share/wishlist_share.dart';
import 'package:giftplanner/ui/share_page.dart';

/// The whole promise of a shared wishlist is one round trip: a list goes out,
/// an item comes back, and it only becomes the owner's when the owner says so.
/// These tests run that trip for real - the code is built, carried as text,
/// opened by the other side and imported - and then run the three ways it must
/// fail: edited on the way, past its date, and opened a second time.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppSpec spec;
  late ContentPack content;

  setUpAll(() async {
    final specJson = jsonDecode(await rootBundle.loadString('assets/spec.json'))
        as Map<String, dynamic>;
    final contentJson =
        jsonDecode(await rootBundle.loadString('assets/content.json'))
            as Map<String, dynamic>;
    spec = AppSpec.fromJson(specJson);
    content = ContentPack.fromJson(contentJson);
  });

  Future<AppController> fresh() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final controller = AppController.forTest(spec, content, prefs);
    controller.language = 'en';
    return controller;
  }

  Future<void> addGift(
    AppController c, {
    String person = 'Sara',
    String occasion = 'birthday',
    String idea = 'Bath towels',
    num amount = 40,
    String id = 'own-1',
  }) async {
    await c.saveRecord(<String, dynamic>{
      'id': id,
      'person': person,
      'occasion': occasion,
      'idea': idea,
      'amount': amount,
      'date': '2026-01-12',
      'createdAt': '2026-01-02T09:00:00.000',
    });
  }

  test('a list goes out and an item comes back only when the owner accepts',
      () async {
    final c = await fresh();
    await addGift(c);

    // The owner shares one list for one occasion.
    final share = await c.shareListFor('Sara', 'birthday');
    final message = shareMessage(share, arabic: false);
    expect(message, contains('Bath towels'));
    expect(message, contains('GPW1.'));

    // The recipient opens it in their own app and adds something.
    final opened = openShareCode(message);
    expect(opened.ok, isTrue);
    final theirs = opened.share!;
    expect(theirs.person, 'Sara');
    expect(theirs.items.single.title, 'Bath towels');
    final reply = replyCode(theirs, [newReplyItem('Cast iron pan', 60)]);

    // Back at the owner: waiting, not landed.
    final result = await c.importShareReply(reply);
    expect(result.status, ShareImport.added);
    expect(result.count, 1);
    expect(c.pendingAdditions.single.title, 'Cast iron pan');
    expect(c.pendingAdditions.single.amount, 60);
    expect(c.pendingAdditions.single.signed, isTrue);
    expect(c.records.any((r) => r['idea'] == 'Cast iron pan'), isFalse,
        reason: 'nothing may land before the owner says yes');

    // The yes.
    await c.acceptPending(c.pendingAdditions.single);
    expect(c.pendingAdditions, isEmpty);
    final landed = c.records.firstWhere((r) => r['idea'] == 'Cast iron pan');
    expect(landed['person'], 'Sara');
    expect(landed['occasion'], 'birthday');
    expect(landed['date'], '2026-01-12');
    expect(landed['amount'], 60);
  });

  test('a reply that was edited on the way is refused', () async {
    final c = await fresh();
    await addGift(c);
    final share = await c.shareListFor('Sara', 'birthday');
    final reply = replyCode(share, [newReplyItem('Cast iron pan', 60)]);

    // Someone re-encodes the payload with a cheaper price and keeps the old
    // signature: exactly what an edited code looks like.
    final match = RegExp(r'(GPR1)\.([A-Za-z0-9_-]+)\.([A-Za-z0-9_-]+)')
        .firstMatch(reply)!;
    final body = match.group(2)!;
    final padded = body.padRight((body.length + 3) & ~3, '=');
    final payload =
        jsonDecode(utf8.decode(base64Url.decode(padded))) as Map<String, dynamic>;
    ((payload['a'] as List).first as List)[2] = 1;
    final edited = base64Url
        .encode(utf8.encode(jsonEncode(payload)))
        .replaceAll('=', '');
    final tampered = 'GPR1.$edited.${match.group(3)}';

    final result = await c.importShareReply(tampered);
    expect(result.status, ShareImport.tampered);
    expect(c.pendingAdditions, isEmpty);
  });

  test('a list past its date takes nothing, and its code will not open',
      () async {
    final c = await fresh();
    await addGift(c);
    final stale = ShareRecord(
      id: 'stale-1',
      person: 'Sara',
      occasion: 'birthday',
      date: '2026-01-12',
      key: newShareKey(),
      createdAt: DateTime.now().subtract(const Duration(days: 30)),
      expiresAt: DateTime.now().subtract(const Duration(days: 1)),
      items: const [ShareItem(id: 'o0', title: 'Bath towels')],
    );
    c.shareStore.shares.add(stale);

    // The share code itself says so when the recipient opens it.
    expect(openShareCode(shareCode(stale)).error, ShareCodeError.expired);

    // And a reply written before it lapsed is still refused on the way in.
    final reply = replyCode(stale, [newReplyItem('Scarf', 25)]);
    final result = await c.importShareReply(reply);
    expect(result.status, ShareImport.expired);
    expect(c.pendingAdditions, isEmpty);
  });

  test('the same reply opened twice adds one item, never two', () async {
    final c = await fresh();
    await addGift(c);
    final share = await c.shareListFor('Sara', 'birthday');
    final reply = replyCode(share, [newReplyItem('Cast iron pan', 60)]);

    expect((await c.importShareReply(reply)).status, ShareImport.added);
    expect(c.pendingAdditions.length, 1);
    expect((await c.importShareReply(reply)).status, ShareImport.duplicate);
    expect(c.pendingAdditions.length, 1);

    await c.acceptPending(c.pendingAdditions.single);
    final afterAccept = c.records.length;
    expect((await c.importShareReply(reply)).status, ShareImport.duplicate);
    expect(c.records.length, afterAccept,
        reason: 'an accepted item cannot come back through the same reply');
  });

  test('someone with no app replies in words, and their lines wait for a yes',
      () async {
    final c = await fresh();
    await addGift(c);
    await c.shareListFor('Sara', 'birthday');

    final result = await c.importShareReply('- Cast iron pan \$60\nwool socks 20');
    expect(result.status, ShareImport.added);
    expect(result.count, 2);
    expect(c.pendingAdditions.map((p) => p.title),
        ['Cast iron pan', 'wool socks']);
    expect(c.pendingAdditions.first.amount, 60);
    expect(c.pendingAdditions.last.amount, 20);
    expect(c.pendingAdditions.every((p) => !p.signed), isTrue,
        reason: 'a typed line is not signed, and the screen has to say so');

    // The same words pasted again change nothing.
    expect((await c.importShareReply('- Cast iron pan \$60\nwool socks 20')).status,
        ShareImport.duplicate);
    expect(c.pendingAdditions.length, 2);

    // A list pasted into the reply box is not a reply.
    final share = await c.shareListFor('Sara', 'birthday');
    expect((await c.importShareReply(shareMessage(share, arabic: false))).status,
        ShareImport.isShare);
  });

  testWidgets('the share screen shows a pasted reply waiting, then accepts it',
      (tester) async {
    tester.view.physicalSize = const Size(320 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final c = await fresh();
    await addGift(c);
    await c.shareListFor('Sara', 'birthday');

    await tester.pumpWidget(AppScope(
      controller: c,
      child: MaterialApp(
        theme: AppTheme.build(c.spec, Brightness.light),
        home: const SharePage(),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Waiting for your yes'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.enterText(find.byType(TextField).first, 'Wool socks 20');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Check it'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Wool socks'), findsOneWidget);
    // 320 dp is the narrowest phone the fleet ships to: the row that carries
    // the chip and the two answers has to fit there, in either language.
    expect(tester.takeException(), isNull);
    expect(c.records.any((r) => r['idea'] == 'Wool socks'), isFalse);

    await tester.tap(find.text('Add it'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(c.pendingAdditions, isEmpty);
    expect(c.records.any((r) => r['idea'] == 'Wool socks'), isTrue);
  });
}
