import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:venera/foundation/app.dart';
import 'package:venera/foundation/appdata.dart';
import 'package:venera/fork/gamepad_focus.dart';
import 'package:venera/fork/hardware_keys.dart';
import 'package:venera/fork/input_key_map.dart';
import 'package:venera/utils/translations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const keysChannel = MethodChannel('venera/keys');
  late Directory temporary;

  setUpAll(() async {
    temporary = Directory.systemTemp.createTempSync('fork-gamepad-focus-');
    App.dataPath = temporary.path;
    await AppTranslation.init();
  });

  tearDownAll(() async {
    await appdata.saveData(false);
    temporary.deleteSync(recursive: true);
  });

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(keysChannel, (call) async => null);
    appdata.settings['language'] = 'en-US';
    appdata.settings['inputKeyMap'] = null;
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic;
    InputKeyCapture.active = false;
  });

  tearDown(() {
    InputKeyCapture.active = false;
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(keysChannel, null);
  });

  HardwareKeyEvent event(String payload) => HardwareKeyEvent.parse(payload)!;

  KeyEvent keyDown(LogicalKeyboardKey key) => KeyDownEvent(
    physicalKey: PhysicalKeyboardKey(key.keyId),
    logicalKey: key,
    timeStamp: const Duration(milliseconds: 1),
  );

  testWidgets('webgamepad moves focus, A confirms, B goes back', (
    tester,
  ) async {
    final tabs = <String>[];
    late BuildContext homeContext;
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: App.rootNavigatorKey,
        builder: (context, child) => GamepadFocusHost(child: child!),
        home: Builder(
          builder: (context) {
            homeContext = context;
            return Scaffold(
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ElevatedButton(
                      autofocus: true,
                      onPressed: () => tabs.add('first'),
                      child: const Text('First'),
                    ),
                    ElevatedButton(
                      onPressed: () => tabs.add('second'),
                      child: const Text('Second'),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(FocusManager.instance.primaryFocus?.context?.widget, isNotNull);

    final input = GamepadInput();
    // DPAD down moves focus from the first to the second button.
    expect(input.handleHardwareKey(event('gamepad:20')), isTrue);
    await tester.pump();
    // Gamepad A confirms the focused button.
    expect(input.handleHardwareKey(event('gamepad:96')), isTrue);
    await tester.pump();
    expect(tabs, ['second']);

    // Gamepad B goes back (pops the pushed page).
    Navigator.of(homeContext).push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Center(child: Text('Pushed'))),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Pushed'), findsOneWidget);
    expect(input.handleHardwareKey(event('gamepad:97')), isTrue);
    await tester.pumpAndSettle();
    expect(find.text('Pushed'), findsNothing);
    expect(find.text('First'), findsOneWidget);

    // Reader route ownership suppresses app focus handling.
    final readerOwner = Object();
    ReaderInputScope.setActive(readerOwner, true);
    expect(input.handleHardwareKey(event('gamepad:96')), isFalse);
    ReaderInputScope.remove(readerOwner);
    // Capture dialog also suspends it.
    InputKeyCapture.active = true;
    expect(input.handleHardwareKey(event('gamepad:96')), isFalse);
    InputKeyCapture.active = false;
    expect(tester.takeException(), isNull);
  });

  testWidgets('directional focus reaches sidebar outside nested navigator', (
    tester,
  ) async {
    final taps = <String>[];
    final sidebarNode = FocusNode();
    final contentNode = FocusNode();
    addTearDown(() {
      sidebarNode.dispose();
      contentNode.dispose();
    });
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: App.rootNavigatorKey,
        builder: (context, child) => GamepadFocusHost(child: child!),
        home: Scaffold(
          body: Row(
            children: [
              SizedBox(
                width: 120,
                child: Center(
                  child: ElevatedButton(
                    focusNode: sidebarNode,
                    onPressed: () => taps.add('sidebar'),
                    child: const Text('Sidebar'),
                  ),
                ),
              ),
              Expanded(
                child: Navigator(
                  onGenerateRoute: (_) => MaterialPageRoute<void>(
                    builder: (_) => Center(
                      child: ElevatedButton(
                        focusNode: contentNode,
                        autofocus: true,
                        onPressed: () => taps.add('content'),
                        child: const Text('Content'),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(contentNode.hasPrimaryFocus, isTrue);

    final input = GamepadInput();
    // Left leaves the nested Navigator route scope and reaches the sidebar.
    expect(input.handleHardwareKey(event('gamepad:21')), isTrue);
    await tester.pump();
    expect(sidebarNode.hasPrimaryFocus, isTrue);
    // Confirm activates the sidebar button.
    expect(input.handleHardwareKey(event('gamepad:96')), isTrue);
    await tester.pump();
    expect(taps, ['sidebar']);
    // Right returns to the content button.
    expect(input.handleHardwareKey(event('gamepad:22')), isTrue);
    await tester.pump();
    expect(contentNode.hasPrimaryFocus, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('confirm seeds a persistent focus when a page has none', (
    tester,
  ) async {
    final taps = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: App.rootNavigatorKey,
        home: Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => taps.add('only'),
              child: const Text('Only'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final input = GamepadInput();
    // First confirm seeds focus without activating.
    expect(input.handleHardwareKey(event('gamepad:96')), isTrue);
    await tester.pump();
    expect(taps, isEmpty);
    final seeded = FocusManager.instance.primaryFocus;
    expect(seeded, isNotNull);
    expect(
      seeded!.context?.findAncestorWidgetOfExactType<ElevatedButton>(),
      isNotNull,
    );
    // Second confirm activates the focused control.
    expect(input.handleHardwareKey(event('gamepad:96')), isTrue);
    await tester.pump();
    expect(taps, ['only']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('direction repeat is throttled and mapped confirm works', (
    tester,
  ) async {
    final taps = <String>[];
    final nodes = [FocusNode(), FocusNode(), FocusNode()];
    addTearDown(() {
      for (final node in nodes) {
        node.dispose();
      }
    });
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: App.rootNavigatorKey,
        builder: (context, child) => GamepadFocusHost(child: child!),
        home: Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < 3; i++)
                  ElevatedButton(
                    focusNode: nodes[i],
                    autofocus: i == 0,
                    onPressed: () => taps.add('$i'),
                    child: Text('Button $i'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(nodes[0].hasPrimaryFocus, isTrue);

    var now = DateTime(2026, 1, 1);
    final input = GamepadInput(now: () => now);
    expect(input.handleHardwareKey(event('gamepad:20')), isTrue);
    await tester.pump();
    expect(nodes[1].hasPrimaryFocus, isTrue);

    // Repeats inside the 80 ms gap are ignored.
    expect(input.handleHardwareKey(event('gamepad:20:repeat')), isTrue);
    await tester.pump();
    expect(nodes[1].hasPrimaryFocus, isTrue);
    now = now.add(const Duration(milliseconds: 100));
    expect(input.handleHardwareKey(event('gamepad:20:repeat')), isTrue);
    await tester.pump();
    expect(nodes[2].hasPrimaryFocus, isTrue);

    // A custom key mapped to confirm activates the focused control.
    appdata.settings['inputKeyMap'] = {
      inputKeySpec(LogicalKeyboardKey.gameButtonX): InputAction.confirm.name,
    };
    expect(input.handleHardwareKey(event('gamepad:99')), isTrue);
    await tester.pump();
    expect(taps, ['2']);

    // Framework keys mapped to confirm work outside the reader too.
    appdata.settings['inputKeyMap'] = {
      inputKeySpec(LogicalKeyboardKey.keyP): InputAction.confirm.name,
    };
    expect(input.handleFrameworkKey(keyDown(LogicalKeyboardKey.keyP)), isTrue);
    await tester.pump();
    expect(taps, ['2', '2']);
    // Physical gamepad A through Flutter's own keyboard pipeline activates
    // exactly once (host seeds focus, Flutter's default activates).
    await tester.sendKeyEvent(LogicalKeyboardKey.gameButtonA);
    await tester.pump();
    expect(taps, ['2', '2', '2']);
    expect(tester.takeException(), isNull);
  });
}
