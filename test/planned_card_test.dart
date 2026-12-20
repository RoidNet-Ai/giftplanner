import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:giftplanner/app.dart';
import 'package:giftplanner/data/store.dart';

/// The planned-against-spent card has to reconcile with itself: Planned and
/// Spent are the sum of the rows under them, left is Planned minus Spent, and
/// Spent is the same quantity as the year strip's figure. Four ways it did not:
/// a sum line naming three of seven occasions against the total of all seven, a
/// Spent that counted only occasions carrying a plan, records with no occasion
/// dropped from a card that claims to total the year, and a refund entered as a
/// negative amount subtracted by the strip and ignored by the card.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the card adds up, including a spend with no plan and no occasion',
      (tester) async {
    final year = DateTime.now().year;
    final records = [
      // plan 100, spent 60
      {'person': 'Maha', 'occasion': 'birthday', 'amount': 60, 'budget': 100, 'date': '$year-02-10'},
      // no occasion: plan 50, nothing spent - used to vanish entirely
      {'person': 'Faisal', 'occasion': '', 'amount': 0, 'budget': 50, 'date': '$year-03-01'},
      // spend with no plan - used to sit outside the spent figure
      {'person': 'Noura', 'occasion': 'wedding', 'amount': 40, 'budget': 0, 'date': '$year-04-02'},
      // a refund typed as a negative amount: the strip above subtracts it, so a
      // card that skips it disagrees with the strip by exactly that amount
      {'person': 'Sami', 'occasion': 'birthday', 'amount': -20, 'budget': 0, 'date': '$year-05-04'},
    ];
    SharedPreferences.setMockInitialValues({
      'language': 'en',
      'records': jsonEncode(records),
      'examples_seeded': true,
    });
    final c = await AppController.load();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(RoidApp(controller: c, showIntro: false));
    await tester.pump(const Duration(milliseconds: 400));

    final planned = formatAmount(150, c.currency);
    final spent = formatAmount(80, c.currency);
    final left = formatAmount(70, c.currency);

    expect(find.text(planned), findsWidgets,
        reason: 'Planned is not the sum of the rows: expected $planned');
    expect(find.text(spent), findsNWidgets(2),
        reason: 'the strip and the card must show one spent figure, $spent');
    expect(find.text(left), findsWidgets,
        reason: 'left is not Planned minus Spent: expected $left');

    // The reconciliation line names the total and never enumerates terms that
    // cannot add up to it.
    final s = c.strings;
    final line = s
        .tn('plannedAcross', 3)
        .replaceAll('{total}', planned);
    expect(find.text(line), findsOneWidget,
        reason: 'the sum line does not read "$line"');
    expect(line.contains('+'), isFalse);
  });
}
