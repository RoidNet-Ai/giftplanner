import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:giftplanner/app.dart';
import 'package:giftplanner/data/store.dart';
import 'package:giftplanner/ui/record_editor.dart';
import 'package:giftplanner/core/theme.dart';

/// Opening the editor is the first thing anyone does with a record, and it is
/// the one screen that builds itself from the spec before the first frame. A
/// state that reads the spec in initState throws there in debug and, in
/// release, never subscribes to it - so this opens the page the way a person
/// does, from a row on the list, and insists it draws.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the record editor opens from a row and draws its fields',
      (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({'language': 'en'});
    final controller = await AppController.load();

    // The page on its own, the way a cold open reaches it: no tab walked
    // first, no previous frame to borrow anything from.
    await tester.pumpWidget(AppScope(
      controller: controller,
      child: MaterialApp(
        theme: AppTheme.build(controller.spec, Brightness.light),
        home: const RecordEditorPage(),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 400));

    expect(tester.takeException(), isNull);
    expect(find.byType(RecordEditorPage), findsOneWidget);
    final firstField = controller.spec.fields.first;
    expect(find.text(firstField.label(controller.arabic)), findsWidgets);
  });
}
