// Store-art captures, not regression goldens.
//
// These frames feed store/screenshots/tools/render.py. Every frame is the app's
// own widget tree drawn at phone size and written straight to PNG: no painted
// screens, nothing compared by the suite.
//
//   flutter test test/store_shots_test.dart
//
// Records are seeded through the same prefs keys the app reads, so the screens
// show filled, believable gifts in both languages. The app's own capture
// helpers (tool/cap_en_test.dart, tool/cap_ar_test.dart) are the author's and
// are left alone: they shoot 390x844 into tool/shots, which is not a store size.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:giftplanner/app.dart';
import 'package:giftplanner/core/theme.dart';
import 'package:giftplanner/data/store.dart';
import 'package:giftplanner/ui/calendar_page.dart';
import 'package:giftplanner/ui/ideas_page.dart';
import 'package:giftplanner/ui/library_page.dart';
import 'package:giftplanner/ui/plan_page.dart';
import 'package:giftplanner/ui/shopping_page.dart';
import 'package:giftplanner/ui/record_editor.dart';
import 'package:giftplanner/ui/signature_page.dart';
import 'package:giftplanner/ui/tools_page.dart';

import 'package:clock/clock.dart';

/// The instant every frame is drawn at: the day the set was shot. These screens
/// print dates and countdowns, so a capture taken on the wall clock asserts that
/// day - a countdown moves a day per day and the frame goes red with no commit
/// to blame. The harness pins the clock here; lib/ reads it through clock.now().
final DateTime kShotAt = DateTime.utc(2026, 12, 21, 9, 30);

/// A capture test with the clock frozen at [kShotAt] for the whole body, so
/// every date on every frame comes from the pin and not from the runner.
void shotTest(String description, Future<void> Function(WidgetTester tester) body,
    {dynamic skip, Timeout? timeout, List<String>? tags}) {
  testWidgets(description,
      (tester) => withClock(Clock.fixed(kShotAt), () => body(tester)),
      skip: skip, timeout: timeout, tags: tags);
}

// A year of gifts as one list: bought and given, bought and not yet given, and
// a few still only planned. Amounts are whole dollars, which is what the app
// stores and what formatAmount prints without decimals.
const _recordsEn = [
  {'person': 'Mother', 'occasion': 'birthday', 'idea': 'Ceramic tea set', 'budget': 80, 'amount': 72, 'date': '2026-12-24', 'bought': true, 'given': false, 'note': 'The one from the market in Kadıköy.'},
  {'person': 'Sister', 'occasion': 'wedding', 'idea': 'Running shoes and a card', 'budget': 110, 'amount': 120, 'date': '2026-12-12', 'bought': true, 'given': true, 'note': 'Size 38. Over budget, but they were the right pair.'},
  {'person': 'Father', 'occasion': 'birthday', 'idea': 'Wool scarf', 'budget': 40, 'amount': 36, 'date': '2026-11-08', 'bought': true, 'given': true, 'note': 'Grey, the one he lost last winter.'},
  {'person': 'Best friend', 'occasion': 'wedding', 'idea': 'Coffee grinder', 'budget': 70, 'amount': 65, 'date': '2026-12-05', 'bought': true, 'given': true, 'note': 'The burr one, not the blade.'},
  {'person': 'Nephew', 'occasion': 'eid', 'idea': 'Building blocks', 'budget': 30, 'amount': 25, 'date': '2026-12-20', 'bought': true, 'given': false, 'note': 'The 120-piece set.'},
  {'person': 'Colleague', 'occasion': 'holiday', 'idea': 'A book and a card', 'budget': 20, 'amount': 20, 'date': '2026-12-18', 'bought': false, 'given': false, 'note': 'Something from her wish list.'},
  {'person': 'Mother-in-law', 'occasion': 'holiday', 'idea': 'Silk scarf', 'budget': 50, 'amount': 45, 'date': '2026-12-22', 'bought': false, 'given': false, 'note': ''},
  {'person': 'Brother', 'occasion': 'graduation', 'idea': 'Leather notebook', 'budget': 35, 'amount': 35, 'date': '2026-11-15', 'bought': true, 'given': true, 'note': 'His name on the cover.'},
  {'person': 'Teacher', 'occasion': 'other', 'idea': 'Box of chocolates', 'budget': 15, 'amount': 15, 'date': '2026-12-19', 'bought': false, 'given': false, 'note': ''},
  {'person': 'Cousin', 'occasion': 'anniversary', 'idea': 'Photo frame', 'budget': 25, 'amount': 22, 'date': '2026-12-28', 'bought': false, 'given': false, 'note': 'For the wedding photo.'},
  {'person': 'Neighbour', 'occasion': 'holiday', 'idea': 'Olive oil and bread', 'budget': 18, 'amount': 18, 'date': '2026-12-30', 'bought': false, 'given': false, 'note': ''},
  // One gift due after this month, so the shopping list's two figures differ:
  // what is due this month and what is still to buy are the same number only
  // when every unbought gift happens to fall in the current month, and two
  // identical totals side by side read as a broken page.
  {'person': 'Niece', 'occasion': 'birthday', 'idea': 'Art set', 'budget': 40, 'amount': 38, 'date': '2027-01-10', 'bought': false, 'given': false, 'note': ''},
];

const _recordsAr = [
  {'person': 'أمي', 'occasion': 'birthday', 'idea': 'طقم شاي خزفي', 'budget': 80, 'amount': 72, 'date': '2026-12-24', 'bought': true, 'given': false, 'note': 'الذي من سوق قاضي كوي.'},
  {'person': 'أختي', 'occasion': 'wedding', 'idea': 'حذاء جري وبطاقة', 'budget': 110, 'amount': 120, 'date': '2026-12-12', 'bought': true, 'given': true, 'note': 'مقاس 38. تجاوزت الميزانية، لكنه الحذاء الصحيح.'},
  {'person': 'أبي', 'occasion': 'birthday', 'idea': 'وشاح صوف', 'budget': 40, 'amount': 36, 'date': '2026-11-08', 'bought': true, 'given': true, 'note': 'رمادي، الذي أضاعه الشتاء الماضي.'},
  {'person': 'أعز صديقة', 'occasion': 'wedding', 'idea': 'مطحنة قهوة', 'budget': 70, 'amount': 65, 'date': '2026-12-05', 'bought': true, 'given': true, 'note': 'التي بالترس، لا الشفرة.'},
  {'person': 'ابن أخي', 'occasion': 'eid', 'idea': 'مكعبات بناء', 'budget': 30, 'amount': 25, 'date': '2026-12-20', 'bought': true, 'given': false, 'note': 'الطقم ذو 120 قطعة.'},
  {'person': 'زميلة العمل', 'occasion': 'holiday', 'idea': 'كتاب وبطاقة', 'budget': 20, 'amount': 20, 'date': '2026-12-18', 'bought': false, 'given': false, 'note': 'شيء من قائمة أمنياتها.'},
  {'person': 'أم زوجي', 'occasion': 'holiday', 'idea': 'وشاح حرير', 'budget': 50, 'amount': 45, 'date': '2026-12-22', 'bought': false, 'given': false, 'note': ''},
  {'person': 'أخي', 'occasion': 'graduation', 'idea': 'دفتر جلدي', 'budget': 35, 'amount': 35, 'date': '2026-11-15', 'bought': true, 'given': true, 'note': 'اسمه على الغلاف.'},
  {'person': 'الأستاذة', 'occasion': 'other', 'idea': 'علبة شوكولاتة', 'budget': 15, 'amount': 15, 'date': '2026-12-19', 'bought': false, 'given': false, 'note': ''},
  {'person': 'ابنة عمي', 'occasion': 'anniversary', 'idea': 'إطار صورة', 'budget': 25, 'amount': 22, 'date': '2026-12-28', 'bought': false, 'given': false, 'note': 'لصورة الزفاف.'},
  {'person': 'الجارة', 'occasion': 'holiday', 'idea': 'زيت زيتون وخبز', 'budget': 18, 'amount': 18, 'date': '2026-12-30', 'bought': false, 'given': false, 'note': ''},
  {'person': 'ابنة الأخت', 'occasion': 'birthday', 'idea': 'طقم رسم', 'budget': 40, 'amount': 38, 'date': '2027-01-10', 'bought': false, 'given': false, 'note': ''},
];

/// Where the frames go, found from wherever the test runner starts: the first
/// ancestor that holds a store/ directory. Keeps the captures out of test/.
String captureDir() {
  var d = Directory.current;
  for (var i = 0; i < 4; i++) {
    if (Directory('${d.path}/store').existsSync()) return '${d.path}/store/captures';
    d = d.parent;
  }
  return 'store/captures';
}

Future<ByteData> _file(String path) async {
  final bytes = await File(path).readAsBytes();
  return ByteData.sublistView(bytes);
}

/// Fonts come from the app's own assets; the icon font is not bundled, so it is
/// read from the SDK cache the same way the author's capture helpers do. A
/// missing icon font draws boxes in the frame; it does not fail the render.
Future<void> _loadFonts() async {
  final en = FontLoader('Noto Sans')
    ..addFont(rootBundle.load('assets/fonts/noto/NotoSans-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/noto/NotoSans-Bold.ttf'));
  await en.load();
  final ar = FontLoader('Almarai')
    ..addFont(rootBundle.load('assets/fonts/almarai/Almarai-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/almarai/Almarai-Bold.ttf'))
    ..addFont(rootBundle.load('assets/fonts/almarai/Almarai-ExtraBold.ttf'));
  await ar.load();
  final icons = FontLoader('MaterialIcons');
  var loaded = 0;
  try {
    icons.addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    loaded++;
  } catch (_) {
    // Not in the test bundle on this SDK; the cache path below covers it.
  }
  final root = Platform.environment['FLUTTER_ROOT'];
  for (final p in [
    if (root != null && root.isNotEmpty)
      '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    '${Platform.environment['HOME'] ?? ''}/sdk/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    '/tmp/sdk/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  ]) {
    if (!File(p).existsSync()) continue;
    icons.addFont(_file(p));
    loaded++;
  }
  if (loaded > 0) await icons.load();
}

Future<AppController> _boot({required bool arabic}) async {
  // Every capture is its own pump, and the app is booted again for each
  // language. Without the reset the second boot hangs on a getInstance() whose
  // completer the previous boot already completed.
  SharedPreferences.resetStatic();
  SharedPreferences.setMockInitialValues({
    'records': jsonEncode(arabic ? _recordsAr : _recordsEn),
    // One ticked task in every chapter, not only calendar and budget: the
    // guide frame lists them all, and ideas, buying and etiquette reading
    // "0 of 6" beside chapters in progress looks like an app nobody opened.
    // The same seed serves both languages; only the records differ.
    'tasks': jsonEncode(<String, bool>{
      'a1t1': true,
      'a2t1': true,
      'b1t1': true,
      'c1t1': true,
      'd1t1': true,
      'oc1-1': true,
      'id1-1': true,
      'et1-1': true,
      'p1t1': true,
    }),
    'example_seeded': true,
    'example_active': false,
    'intro_seen': true,
    'language': arabic ? 'ar' : 'en',
    'currency': 'USD',
  });
  return AppController.load();
}

/// Where the current pass writes. Apple captures go to store/captures, Play
/// captures to store/captures_play: same screens, same seeds, two sizes.
String _shootDir = '';

Future<void> _shoot(WidgetTester tester, GlobalKey key, String name) async {
  final dir = _shootDir.isEmpty ? captureDir() : _shootDir;
  final path = '$dir/$name.png';
  // Evidence for the shared capture guard, written in the same breath as the
  // PNG from the tree being rasterised: which frame, the app root found in
  // it, whether an ErrorWidget stood in for a screen, and the visible words.
  // A frame with no tree dump beside it is UNVERIFIED and fails the run.
  final texts = <String>{};
  var root = '';
  var errorWidget = false;
  void walk(Element element) {
    final widget = element.widget;
    final type = widget.runtimeType.toString();
    if (root.isEmpty &&
        (type == 'RoidApp' || type == 'AppScope' || type == 'MaterialApp')) {
      root = type;
    }
    if (type == 'ErrorWidget') errorWidget = true;
    String? text;
    if (widget is Text) text = widget.data;
    if (widget is RichText) text = widget.text.toPlainText();
    final clean = text?.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (clean != null && clean.isNotEmpty) texts.add(clean);
    element.visitChildren(walk);
  }

  key.currentContext!.visitChildElements(walk);
  // Always rewrite the PNG, and write the tree evidence only after that
  // rewrite. Returning early because a PNG already existed left fresh
  // evidence beside a stale capture, so an old frame could reach a store
  // set claiming to be from the current commit.
  final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3.0);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
    image.dispose();
  });
  File('$dir/tree-$name.txt').writeAsStringSync([
    'frame: $name.png',
    'root: $root',
    'route: /$name',
    'error-widget: ${errorWidget ? 'present' : 'absent'}',
    for (final text in texts.take(80)) 'text: $text',
    '',
  ].join('\n'));
}

/// The app's own theme and scope around one page, so a capture does not depend
/// on tapping through an animated shell.
Future<void> _pumpPage(
  WidgetTester tester,
  AppController controller,
  GlobalKey key,
  Widget page,
) async {
  await tester.pumpWidget(
    RepaintBoundary(
      key: key,
      child: AppScope(
        controller: controller,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.build(controller.spec, Brightness.light,
              arabic: controller.arabic),
          locale: controller.arabic ? const Locale('ar') : const Locale('en'),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: page,
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  // The test renderer draws shadows as solid shapes by default, which turns a
  // soft card shadow into a black ring. Draw the real shadow.
  debugDisableShadows = false;

  setUpAll(() async {
    Directory(captureDir()).createSync(recursive: true);
    await _loadFonts();
  });

  // One test, two boots: a second test in the same file hangs on the prefs
  // instance the first one completed. That is why the author's own capture
  // helpers are one file per language; this harness boots twice inside one
  // test instead, so it stays a single file.
  shotTest('capture en and ar frames', (tester) async {
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = true);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // Apple 6.7in at 1170x2900, then Play's 9:16 at 1080x1920 (360x640 logical,
    // a real Play phone), then the iPad canvas at 2064x2752 at ratio 2.0, which
    // is 1032 logical px wide - the tablet layout, not a phone blown up. Same
    // pages, same seeds, measured separately: the Play card is a different
    // height and the tablet is a different composition, so neither set's bands
    // are the Apple ones.
    for (final pass in const [
      (size: Size(1170, 2900), dir: '', dpr: 3.0),
      (size: Size(1080, 1920), dir: '_play', dpr: 3.0),
      (size: Size(2064, 2752), dir: '_tablet', dpr: 2.0),
    ]) {
      tester.view.physicalSize = pass.size;
      tester.view.devicePixelRatio = pass.dpr;
      _shootDir = captureDir() + pass.dir;
      Directory(_shootDir).createSync(recursive: true);

      for (final arabic in [false, true]) {
        // Both languages carry their token: the capture guard only recognises
        // a locale pair when each name declares a language, and a bare name
        // declares none.
        final suffix = arabic ? '_ar' : '_en';
        final controller = await _boot(arabic: arabic);
        final key = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(key: key, child: RoidApp(controller: controller)),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));

        // The year: the total, what is still to buy, and the next gift due.
        await _shoot(tester, key, 'home$suffix');

        // The list itself, with the filters and the year's total.
        await tester.tap(find.byType(NavigationDestination).at(2));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        await _shoot(tester, key, 'records$suffix');

        // Per person: who the year is spent on.
        final peopleKey = GlobalKey();
        await _pumpPage(tester, controller, peopleKey, const PeoplePage());
        await _shoot(tester, peopleKey, 'people$suffix');

        // One gift, open: the tea set for her mother, bought and not yet given.
        final entryKey = GlobalKey();
        await _pumpPage(
          tester,
          controller,
          entryKey,
          RecordEditorPage(
            record: Map<String, dynamic>.from(
              (arabic ? _recordsAr : _recordsEn)[0],
            ),
          ),
        );
        await _shoot(tester, entryKey, 'entry$suffix');


        // The guide, with its first rule open so the frame shows the steps and
        // not only the headings.
        final chapterKey = GlobalKey();
        final chapter = controller.content.chapters.firstWhere(
          (c) => c.id == 'budget',
          orElse: () => controller.content.chapters.first,
        );
        await _pumpPage(
          tester,
          controller,
          chapterKey,
          ChapterPage(chapter: chapter),
        );
        final tile = find.byType(ExpansionTile).first;
        if (tile.evaluate().isNotEmpty) {
          await tester.tap(tile);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
        }
        await _shoot(tester, chapterKey, 'chapter$suffix');

        // The guide's other chapters are not captured. Each one draws the same
        // chapter page with a different heading - the guard measured them at
        // 0.6 to 1.8 percent apart, which is one picture twice - and a store set
        // may not show one screen as two. The pages that were pretending to be
        // them now exist and are captured below, so the duplicates are gone
        // rather than exempted.

        // The four pages that answer questions the list cannot: when the gifts
        // fall due, what each month has to carry, what is still to buy, and the
        // candidates nobody has committed to. Each is its own page with its own
        // content, so each is its own capture rather than a chapter heading
        // over the same chapter page.
        final calendarKey = GlobalKey();
        await _pumpPage(tester, controller, calendarKey, const CalendarPage());
        await _shoot(tester, calendarKey, 'calendar_page$suffix');

        final planKey = GlobalKey();
        await _pumpPage(tester, controller, planKey, const PlanPage());
        await _shoot(tester, planKey, 'plan_page$suffix');

        final shopKey = GlobalKey();
        await _pumpPage(tester, controller, shopKey, const ShoppingPage());
        await _shoot(tester, shopKey, 'shopping$suffix');

        // Three ideas, because an empty ideas page is a heading over nothing and
        // says less about the page than one with something in it. They are
        // added to the same controller the other frames use and are not gifts:
        // no total on any other frame moves because of them, which is the
        // distinction the page exists to make.
        for (final idea in const [
          ['Weekend at the coast', 'Mum', 120],
          ['A proper chef knife', 'Omar', 90],
          ['Concert tickets, front row', 'Layla', 0],
        ]) {
          await controller.addIdea({
            'id': 'seed-idea-${idea[0]}',
            'title': idea[0],
            'person': idea[1],
            'amount': idea[2],
          });
        }
        final ideasKey = GlobalKey();
        await _pumpPage(tester, controller, ideasKey, const IdeasPage());
        await _shoot(tester, ideasKey, 'ideas_page$suffix');

        // The budget tools: what the year costs, what is left, and the average
        // per person, with the year's own numbers in them.
        final toolsKey = GlobalKey();
        await _pumpPage(tester, controller, toolsKey, const ToolsPage());
        await _shoot(tester, toolsKey, 'tools$suffix');

        // The guide's table of contents, the tools list and the settings rows:
        // shot every pass, shipped only if one of them is the frame.
        final libraryKey = GlobalKey();
        await _pumpPage(tester, controller, libraryKey, const LibraryPage());
        await _shoot(tester, libraryKey, 'library$suffix');

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      }
    }
  }, timeout: const Timeout(Duration(seconds: 300)));
}
