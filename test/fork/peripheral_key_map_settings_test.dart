import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:venera/foundation/app.dart';
import 'package:venera/foundation/appdata.dart';
import 'package:venera/fork/input_key_map.dart';
import 'package:venera/fork/peripheral_key_map_settings.dart';
import 'package:venera/utils/translations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory temporary;

  setUpAll(() async {
    temporary = Directory.systemTemp.createTempSync('fork-peripheral-key-page-');
    App.dataPath = temporary.path;
    await AppTranslation.init();
  });

  tearDownAll(() async {
    await appdata.saveData(false);
    temporary.deleteSync(recursive: true);
  });

  setUp(() {
    appdata.settings['language'] = 'en-US';
    appdata.settings['inputKeyMap'] = null;
  });

  Future<void> settleSave(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  testWidgets('default bindings render, capture, remove and restore', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(480, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(home: PeripheralKeyMapSettings()),
    );
    await tester.pumpAndSettle();

    final gamepadA = inputKeyLabel(
      inputKeySpec(LogicalKeyboardKey.gameButtonA),
    );
    expect(find.text('Next page'), findsOneWidget);
    expect(find.text(gamepadA), findsOneWidget);

    // Capture a new key for "Next chapter".
    await tester.tap(find.widgetWithText(ListTile, 'Next chapter'));
    await tester.pumpAndSettle();
    expect(find.text('Press a key or gamepad button'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyP);
    await tester.pumpAndSettle();
    await settleSave(tester);
    final pSpec = inputKeySpec(LogicalKeyboardKey.keyP);
    expect(
      InputKeyStore.currentBindings()[pSpec],
      InputAction.nextChapter,
    );
    expect(find.text(inputKeyLabel(pSpec)), findsOneWidget);
    expect(find.text('Press a key or gamepad button'), findsNothing);

    // Removing a key tag unbinds that key and persists the explicit map.
    await tester.runAsync(() async {
      await tester.tap(find.text(gamepadA));
      await Future<void>.delayed(const Duration(milliseconds: 80));
    });
    await settleSave(tester);
    expect(InputKeyStore.actionFor(LogicalKeyboardKey.gameButtonA), isNull);
    expect(appdata.settings['inputKeyMap'], isA<Map>());
    expect(find.text(gamepadA), findsNothing);

    // Restore defaults returns to the unset state.
    await tester.runAsync(() async {
      await tester.tap(find.byTooltip('Restore defaults'));
      await Future<void>.delayed(const Duration(milliseconds: 80));
    });
    await settleSave(tester);
    expect(appdata.settings['inputKeyMap'], isNull);
    expect(find.text(gamepadA), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
