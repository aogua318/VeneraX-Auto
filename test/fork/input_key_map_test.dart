import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:venera/foundation/app.dart';
import 'package:venera/foundation/appdata.dart';
import 'package:venera/fork/input_key_map.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory temporary;

  setUpAll(() async {
    temporary = Directory.systemTemp.createTempSync('fork-input-key-map-');
    App.dataPath = temporary.path;
  });

  tearDownAll(() async {
    await appdata.saveData(false);
    temporary.deleteSync(recursive: true);
  });

  setUp(() {
    appdata.settings['inputKeyMap'] = null;
  });

  test('unset map resolves to the documented default bindings', () {
    final bindings = InputKeyStore.currentBindings();
    expect(
      bindings[inputKeySpec(LogicalKeyboardKey.gameButtonA)],
      InputAction.nextPage,
    );
    expect(
      bindings[inputKeySpec(LogicalKeyboardKey.gameButtonB)],
      InputAction.prevPage,
    );
    expect(
      bindings[inputKeySpec(LogicalKeyboardKey.gameButtonRight1)],
      InputAction.nextPage,
    );
    expect(
      bindings[inputKeySpec(LogicalKeyboardKey.gameButtonLeft1)],
      InputAction.prevPage,
    );
    expect(
      bindings[inputKeySpec(LogicalKeyboardKey.gameButtonRight2)],
      InputAction.nextChapter,
    );
    expect(
      bindings[inputKeySpec(LogicalKeyboardKey.gameButtonLeft2)],
      InputAction.prevChapter,
    );
    expect(
      bindings[inputKeySpec(LogicalKeyboardKey.gameButtonY)],
      InputAction.toggleAutoScroll,
    );
    expect(
      bindings[inputKeySpec(LogicalKeyboardKey.mediaPlayPause)],
      InputAction.toggleAutoScroll,
    );
    for (final key in [
      LogicalKeyboardKey.arrowDown,
      LogicalKeyboardKey.arrowRight,
    ]) {
      expect(bindings[inputKeySpec(key)], InputAction.nextPage);
    }
    for (final key in [
      LogicalKeyboardKey.arrowUp,
      LogicalKeyboardKey.arrowLeft,
    ]) {
      expect(bindings[inputKeySpec(key)], InputAction.prevPage);
    }
  });

  test('explicitly cleared map stays empty instead of restoring defaults', () {
    appdata.settings['inputKeyMap'] = <String, String>{};
    expect(InputKeyStore.currentBindings(), isEmpty);
    expect(InputKeyStore.actionFor(LogicalKeyboardKey.gameButtonA), isNull);
  });

  test('bind, unbind, clear and restore defaults persist', () async {
    final keySpec = inputKeySpec(LogicalKeyboardKey.gameButtonX);
    await InputKeyStore.bind(keySpec, InputAction.increaseScrollSpeed);
    expect(
      InputKeyStore.actionFor(LogicalKeyboardKey.gameButtonX),
      InputAction.increaseScrollSpeed,
    );
    // Defaults stay available alongside the new binding.
    expect(
      InputKeyStore.actionFor(LogicalKeyboardKey.gameButtonA),
      InputAction.nextPage,
    );

    // The same key now only belongs to the latest action.
    await InputKeyStore.bind(keySpec, InputAction.prevPage);
    expect(InputKeyStore.keysFor(InputAction.increaseScrollSpeed), isEmpty);
    expect(InputKeyStore.keysFor(InputAction.prevPage), contains(keySpec));

    await InputKeyStore.unbind(keySpec);
    expect(InputKeyStore.actionFor(LogicalKeyboardKey.gameButtonX), isNull);
    expect(
      InputKeyStore.actionFor(LogicalKeyboardKey.gameButtonA),
      InputAction.nextPage,
    );

    // Removing every binding keeps the explicit empty map.
    for (final key in InputKeyStore.currentBindings().keys.toList()) {
      await InputKeyStore.unbind(key);
    }
    expect(appdata.settings['inputKeyMap'], isA<Map>());
    expect(InputKeyStore.currentBindings(), isEmpty);

    await InputKeyStore.resetDefaults();
    expect(appdata.settings['inputKeyMap'], isNull);
    expect(InputKeyStore.currentBindings(), isNotEmpty);
  });

  test('jump page count defaults to 10 and clamps to 1-999', () {
    expect(inputJumpPageCountOf(null), 10);
    expect(inputJumpPageCountOf('x'), 10);
    expect(inputJumpPageCountOf(5), 5);
    expect(inputJumpPageCountOf(0), 1);
    expect(inputJumpPageCountOf(5000), 999);
  });

  test('jump page actions are valid input actions', () {
    appdata.settings['inputKeyMap'] = {
      inputKeySpec(LogicalKeyboardKey.keyJ): InputAction.jumpForwardPages.name,
      inputKeySpec(LogicalKeyboardKey.keyK): InputAction.jumpBackwardPages.name,
    };
    expect(
      InputKeyStore.actionFor(LogicalKeyboardKey.keyJ),
      InputAction.jumpForwardPages,
    );
    expect(
      InputKeyStore.actionFor(LogicalKeyboardKey.keyK),
      InputAction.jumpBackwardPages,
    );
  });

  test('confirm action is a valid input action', () {
    appdata.settings['inputKeyMap'] = {
      inputKeySpec(LogicalKeyboardKey.gameButtonX): InputAction.confirm.name,
    };
    expect(
      InputKeyStore.actionFor(LogicalKeyboardKey.gameButtonX),
      InputAction.confirm,
    );
  });

  test('only actions bound to a key match', () {
    appdata.settings['inputKeyMap'] = {
      inputKeySpec(LogicalKeyboardKey.gameButtonX):
          InputAction.increaseScrollSpeed.name,
      inputKeySpec(LogicalKeyboardKey.keyP): InputAction.back.name,
    };
    expect(
      InputKeyStore.actionFor(LogicalKeyboardKey.gameButtonX),
      InputAction.increaseScrollSpeed,
    );
    expect(InputKeyStore.actionFor(LogicalKeyboardKey.keyP), InputAction.back);
    expect(InputKeyStore.actionFor(LogicalKeyboardKey.gameButtonA), isNull);
  });
}
