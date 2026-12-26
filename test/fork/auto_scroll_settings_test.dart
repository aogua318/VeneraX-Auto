import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:venera/foundation/app.dart';
import 'package:venera/foundation/appdata.dart';
import 'package:venera/fork/fork_reader_settings_widgets.dart';
import 'package:venera/pages/settings/settings_page.dart';
import 'package:venera/utils/translations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory temporary;

  setUpAll(() async {
    temporary = Directory.systemTemp.createTempSync(
      'fork-auto-scroll-settings-',
    );
    App.dataPath = temporary.path;
    await AppTranslation.init();
  });

  tearDownAll(() async {
    await appdata.saveData(false);
    temporary.deleteSync(recursive: true);
  });

  setUp(() {
    appdata.settings['language'] = 'en-US';
    appdata.settings['deviceId'] = 'fork-auto-scroll-test';
    appdata.settings['deviceSpecificSettings'] = <String, dynamic>{};
    appdata.settings['comicSpecificSettings'] = <String, dynamic>{};
    appdata.settings['autoScrollMsPerScreen'] = 5000;
    appdata.settings['autoScrollOnChapterEnd'] = 'stop';
    appdata.settings['autoScrollResumeAfterTouch'] = false;
    appdata.settings['readerMode'] = 'continuousTopToBottom';
    appdata.settings['autoPageTurningMode'] = 'scroll';
  });

  Future<void> pumpSetting(
    WidgetTester tester, {
    String? comicId,
    String? comicSource,
    bool useDeviceSettings = false,
  }) async {
    tester.view.physicalSize = const Size(500, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ForkAutoScrollMsSetting(
            title: 'Auto scroll speed',
            comicId: comicId,
            comicSource: comicSource,
            useDeviceSettings: useDeviceSettings,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('numeric input snaps to 100 ms and clamps to range', (
    tester,
  ) async {
    await pumpSetting(tester);
    expect(find.text('5000 ms'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '640');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(appdata.settings['autoScrollMsPerScreen'], 600);
    expect(find.text('600 ms'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '999999');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(appdata.settings['autoScrollMsPerScreen'], 600000);

    await tester.enterText(find.byType(TextField), '30');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(appdata.settings['autoScrollMsPerScreen'], 100);
  });

  testWidgets('writes go to the active reader settings scope', (tester) async {
    appdata.settings.setEnabledDeviceSpecificSettings(true);
    appdata.settings.setEnabledComicSpecificSettings('comic', 'source', true);
    await pumpSetting(tester, comicId: 'comic', comicSource: 'source');
    expect(find.text('5000 ms'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '1200');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(
      appdata.settings.getReaderSetting(
        'comic',
        'source',
        'autoScrollMsPerScreen',
      ),
      1200,
    );
    expect(appdata.settings['autoScrollMsPerScreen'], 5000);
  });

  testWidgets('scroll mode settings are searchable and rendered', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ReaderSettings(
            showSearch: true,
            comicId: 'comic',
            comicSource: 'source',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'chapter end');
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('settings-result-Auto scroll at chapter end')),
      findsOneWidget,
    );
    await tester.tap(
      find.byKey(const ValueKey('settings-result-Auto scroll at chapter end')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Auto scroll at chapter end'), findsOneWidget);
    expect(find.text('Resume auto scroll after touch'), findsOneWidget);
    expect(find.text('5000 ms'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
