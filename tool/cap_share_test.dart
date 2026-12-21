import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:giftplanner/app.dart';
import 'package:giftplanner/core/theme.dart';
import 'package:giftplanner/data/spec.dart';
import 'package:giftplanner/data/store.dart';
import 'package:giftplanner/share/wishlist_share.dart';
import 'package:giftplanner/ui/reply_page.dart';
import 'package:giftplanner/ui/records_page.dart';
import 'package:giftplanner/ui/share_page.dart';

/// Frames for looking at, not for comparing: the share screen and the reply
/// screen drawn at phone size with real content in them.
///
///   flutter test tool/cap_share_test.dart --update-goldens
Future<void> _loadFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  final fonts = <String, List<String>>{
    'Almarai': [
      'assets/fonts/almarai/Almarai-Regular.ttf',
      'assets/fonts/almarai/Almarai-Bold.ttf',
    ],
    'Noto Sans': [
      'assets/fonts/noto/NotoSans-Regular.ttf',
      'assets/fonts/noto/NotoSans-Bold.ttf',
    ],
  };
  for (final entry in fonts.entries) {
    final loader = FontLoader(entry.key);
    for (final path in entry.value) {
      final file = File(path);
      if (!file.existsSync()) continue;
      loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    }
    await loader.load();
  }
  final icons = root == null || root.isEmpty
      ? null
      : File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons != null && icons.existsSync()) {
    final iconLoader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
    await iconLoader.load();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('share shots', (tester) async {
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = true);
    await _loadFonts();
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final specJson = jsonDecode(File('assets/spec.json').readAsStringSync())
        as Map<String, dynamic>;
    final contentJson = jsonDecode(File('assets/content.json').readAsStringSync())
        as Map<String, dynamic>;
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final c = AppController.forTest(
        AppSpec.fromJson(specJson), ContentPack.fromJson(contentJson), prefs);
    c.language = 'en';
    for (final row in [
      {'id': 'a', 'person': 'Sara', 'occasion': 'birthday', 'idea': 'Bath towels', 'amount': 40, 'date': '2026-01-12'},
      {'id': 'b', 'person': 'Sara', 'occasion': 'birthday', 'idea': 'Cast iron pan', 'amount': 60, 'date': '2026-01-12'},
      {'id': 'c', 'person': 'Omar', 'occasion': 'wedding', 'idea': 'Coffee machine', 'amount': 220, 'date': '2026-03-04'},
    ]) {
      await c.saveRecord({...row, 'createdAt': '2026-01-02T09:00:00.000'});
    }
    final share = await c.shareListFor('Sara', 'birthday');
    final theirs = openShareCode(shareMessage(share, arabic: false)).share!;
    await c.importShareReply(replyCode(theirs, [newReplyItem('Wool socks', 20)]));
    await c.importShareReply('A hardback cookbook 35');

    Widget wrap(AppController controller, Widget home) => AppScope(
          controller: controller,
          child: MaterialApp(
            theme: AppTheme.build(controller.spec, Brightness.light,
                arabic: controller.arabic),
            locale: controller.arabic ? const Locale('ar') : const Locale('en'),
            supportedLocales: const [Locale('en'), Locale('ar')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: home,
          ),
        );

    await tester.pumpWidget(wrap(c, const RecordsPage()));
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('shots/records_en.png'));

    await tester.pumpWidget(wrap(c, const SharePage()));
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('shots/share_en.png'));

    await tester.tap(find.text('Share').first);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('shots/share_sheet_en.png'));
    await tester.tapAt(const Offset(195, 60));
    await tester.pump(const Duration(milliseconds: 400));

    // Arabic: the same screens in the other language, drawn right to left.
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    final arPrefs = await SharedPreferences.getInstance();
    final ar = AppController.forTest(
        AppSpec.fromJson(specJson), ContentPack.fromJson(contentJson), arPrefs);
    ar.language = 'ar';
    for (final row in [
      {'id': 'a', 'person': 'سارة', 'occasion': 'birthday', 'idea': 'مناشف حمام', 'amount': 40, 'date': '2026-01-12'},
      {'id': 'b', 'person': 'عمر', 'occasion': 'wedding', 'idea': 'آلة قهوة', 'amount': 220, 'date': '2026-03-04'},
    ]) {
      await ar.saveRecord({...row, 'createdAt': '2026-01-02T09:00:00.000'});
    }
    final arShare = await ar.shareListFor('سارة', 'birthday');
    await ar.importShareReply('جوارب صوف 20');
    await tester.pumpWidget(wrap(ar, const SharePage()));
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('shots/share_ar.png'));

    await tester.pumpWidget(wrap(ar, const ReplyPage()));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byType(TextField).first,
        shareMessage(arShare, arabic: true));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('افتح'));
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('shots/reply_ar.png'));

    await tester.pumpWidget(wrap(c, const ReplyPage()));
    await tester.pump(const Duration(milliseconds: 300));
    final field = find.byType(TextField).first;
    await tester.enterText(field, shareMessage(share, arabic: false));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Open'));
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('shots/reply_en.png'));
  });
}
