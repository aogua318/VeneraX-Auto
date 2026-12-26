import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:venera/foundation/app.dart';
import 'package:venera/foundation/appdata.dart';
import 'package:venera/foundation/comic_source/comic_source.dart';
import 'package:venera/foundation/comic_type.dart';
import 'package:venera/foundation/favorites.dart';
import 'package:venera/fork/input_key_map.dart';
import 'package:venera/foundation/history.dart';
import 'package:venera/foundation/image_provider/reader_image.dart';
import 'package:venera/foundation/js_engine.dart';
import 'package:venera/foundation/local.dart';
import 'package:venera/foundation/res.dart';
import 'package:venera/pages/reader/reader.dart';
import 'package:venera/utils/translations.dart';

const _sourceKey = 'fork_peripheral_key_reader_test';
const _comicId = 'peripheral-key-comic';
const _chapters = ComicChapters({'ep1': 'Chapter 1', 'ep2': 'Chapter 2'});
const _pageCounts = {'ep1': 3, 'ep2': 3};
const _colors = [Color(0xFFF44336), Color(0xFF4CAF50)];

List<String> _images(String ep) => [
  for (var page = 1; page <= _pageCounts[ep]!; page++)
    'file://peripheral-key-$ep-$page.png',
];

ComicSource _source() => ComicSource(
  'Peripheral key test',
  _sourceKey,
  null,
  null,
  null,
  null,
  const [],
  null,
  null,
  null,
  null,
  (id, ep) async => Res(_images(ep!)),
  null,
  null,
  '',
  '',
  '1.0.0',
  null,
  null,
  null,
  null,
  null,
  null,
  null,
  null,
  null,
  null,
  null,
  null,
  false,
  false,
  null,
  null,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory temp;

  setUpAll(() async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    temp = Directory.systemTemp.createTempSync('fork-peripheral-key-reader-');
    App.dataPath = temp.path;
    App.cachePath = '${temp.path}/cache';
    await appdata.init();
    await AppTranslation.init();
    await JsEngine().init();
    await ComicSourceManager().init();
    await LocalManager().init();
    await HistoryManager().init();
    await LocalFavoritesManager().init();
    debugDefaultTargetPlatformOverride = null;
  });

  tearDownAll(() async {
    await appdata.saveData(false);
    LocalFavoritesManager().close();
    HistoryManager().close();
    LocalManager().close();
    JsEngine().dispose();
    debugDefaultTargetPlatformOverride = null;
    final parent = Directory.systemTemp.absolute.path;
    if (!temp.absolute.path.startsWith('$parent${Platform.pathSeparator}')) {
      throw StateError('Test directory must remain inside system temp');
    }
    temp.deleteSync(recursive: true);
  });

  Future<History> openReader(
    WidgetTester tester, {
    String mode = 'galleryLeftToRight',
    bool seamless = false,
    String nextPageMode = 'page',
    int distancePercent = 50,
    int initialChapter = 1,
    int initialPage = 1,
  }) async {
    for (final entry in <String, dynamic>{
      'language': 'en-US',
      'readerMode': mode,
      'adaptiveReading': false,
      'showChapterComments': false,
      'enableContinuousChapterReading': seamless,
      'enableClockAndBatteryInfoInReader': false,
      'enableTurnPageByVolumeKey': false,
      'autoRemoveFromReadLater': false,
      'autoFullscreenOnRead': false,
      'enablePageAnimation': false,
      'limitImageWidth': false,
      'readerCenterPageOnTurn': false,
      'readerPageSpacing': 0.0,
      'preloadImageCount': 1,
      'autoPageTurningMode': 'scroll',
      'autoPageTurningInterval': 5,
      'autoScrollMsPerScreen': 1000,
      'autoScrollOnChapterEnd': 'stop',
      'autoScrollResumeAfterTouch': false,
      'continuousNextPageMode': nextPageMode,
      'continuousScrollDistance': distancePercent,
      'enableTapToTurnPages': false,
    }.entries) {
      appdata.settings[entry.key] = entry.value;
    }
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final source = _source();
    ComicSourceManager().add(source);
    for (var chapter = 1; chapter <= 2; chapter++) {
      final images = _images('ep$chapter');
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder).drawColor(_colors[chapter - 1], ui.BlendMode.src);
      final picture = recorder.endRecording();
      final pixels = await tester.runAsync(() => picture.toImage(430, 900));
      picture.dispose();
      for (var page = 1; page <= images.length; page++) {
        for (var callerChapter = 1; callerChapter <= 2; callerChapter++) {
          for (final resize in [false, true]) {
            final provider = ReaderImageProvider(
              images[page - 1],
              _sourceKey,
              _comicId,
              'ep$callerChapter',
              page,
              enableResize: resize,
            );
            PaintingBinding.instance.imageCache.putIfAbsent(
              provider,
              () => OneFrameImageStreamCompleter(
                SynchronousFuture(ImageInfo(image: pixels!.clone())),
              ),
            );
          }
        }
      }
      pixels!.dispose();
    }
    final history = History.fromMap({
      'id': _comicId,
      'type': source.intKey,
      'title': 'Peripheral key test',
      'ep': initialChapter,
      'page': initialPage,
    });
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: App.rootNavigatorKey,
        home: Scaffold(
          body: Reader(
            type: ComicType(source.intKey),
            cid: _comicId,
            name: 'Peripheral key test',
            chapters: _chapters,
            history: history,
            initialChapter: initialChapter,
            initialPage: initialPage,
            author: '',
            tags: const [],
          ),
        ),
      ),
    );
    for (var frame = 0; frame < 8; frame++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.takeException(), isNull);
    return history;
  }

  Future<void> closeReader(WidgetTester tester, History history) async {
    await tester.pumpWidget(const SizedBox());
    var saved = false;
    unawaited(
      HistoryManager().addHistoryAsync(history).then((_) => saved = true),
    );
    for (var i = 0; i < 500 && !saved; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 25));
    }
    expect(saved, isTrue, reason: 'Reader history writes did not settle');
    await tester.pump(const Duration(minutes: 2));
    ComicSourceManager().remove(_sourceKey);
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
  }

  testWidgets('peripheral keys drive reader actions', (tester) async {
    KeyDownEvent down(LogicalKeyboardKey key) => KeyDownEvent(
      physicalKey: PhysicalKeyboardKey(key.keyId),
      logicalKey: key,
      timeStamp: const Duration(milliseconds: 1),
    );
    KeyRepeatEvent repeat(LogicalKeyboardKey key) => KeyRepeatEvent(
      physicalKey: PhysicalKeyboardKey(key.keyId),
      logicalKey: key,
      timeStamp: const Duration(milliseconds: 2),
    );

    // 1. Gallery navigation actions from default bindings, capture suspension
    // and explicit empty map.
    {
      final history = await openReader(tester);
      try {
        final dynamic reader = tester.state(find.byType(Reader));
        appdata.settings['inputKeyMap'] = null;
        expect(reader.page, 1);

        reader.onKeyEvent(down(LogicalKeyboardKey.gameButtonA));
        await tester.pumpAndSettle();
        expect(reader.page, 2);

        // A repeat event is handled like a press once its repeat gap passes.
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 60)),
        );
        reader.onKeyEvent(repeat(LogicalKeyboardKey.gameButtonRight1));
        await tester.pumpAndSettle();
        expect(reader.page, 3);

        reader.onKeyEvent(down(LogicalKeyboardKey.gameButtonB));
        await tester.pumpAndSettle();
        expect(reader.page, 2);

        reader.onKeyEvent(down(LogicalKeyboardKey.gameButtonRight2));
        await tester.pumpAndSettle();
        expect(reader.chapter, 2);
        expect(reader.page, 1);

        // Chapter switches share a 300 ms re-entry lock.
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 320)),
        );
        reader.onKeyEvent(down(LogicalKeyboardKey.gameButtonLeft2));
        await tester.pumpAndSettle();
        expect(reader.chapter, 1);

        // Capture dialog suspends the reader.
        InputKeyCapture.active = true;
        reader.onKeyEvent(down(LogicalKeyboardKey.gameButtonA));
        await tester.pumpAndSettle();
        expect(reader.page, 1);
        InputKeyCapture.active = false;

        // Explicit empty map means unbound, not defaults.
        appdata.settings['inputKeyMap'] = <String, String>{};
        reader.onKeyEvent(down(LogicalKeyboardKey.gameButtonA));
        await tester.pumpAndSettle();
        expect(reader.page, 1);
        expect(tester.takeException(), isNull);
      } finally {
        InputKeyCapture.active = false;
        appdata.settings['inputKeyMap'] = null;
        await closeReader(tester, history);
      }
    }
    // 2. toggleAutoScroll switches continuous mode from page mode to scroll.
    {
      final history = await openReader(tester, mode: 'continuousTopToBottom');
      try {
        final dynamic reader = tester.state(find.byType(Reader));
        appdata.settings['inputKeyMap'] = null;
        appdata.settings['autoPageTurningMode'] = 'page';
        expect(reader.autoPageTurning, isFalse);
        reader.onKeyEvent(down(LogicalKeyboardKey.gameButtonY));
        await tester.pump();
        expect(reader.autoPageTurning, isTrue);
        expect(appdata.settings['autoPageTurningMode'], 'scroll');
        // Rapid second press is throttled (300 ms).
        reader.onKeyEvent(down(LogicalKeyboardKey.gameButtonY));
        await tester.pump();
        expect(reader.autoPageTurning, isTrue);
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 350)),
        );
        reader.onKeyEvent(down(LogicalKeyboardKey.gameButtonY));
        await tester.pump();
        expect(reader.autoPageTurning, isFalse);
        reader.stopAutoPageTurning();
        expect(tester.takeException(), isNull);
      } finally {
        appdata.settings['inputKeyMap'] = null;
        await closeReader(tester, history);
      }
    }
    // 3. Speed actions use the configured key map and the current scope.
    {
      final history = await openReader(tester);
      try {
        final dynamic reader = tester.state(find.byType(Reader));
        appdata.settings['autoScrollMsPerScreen'] = 5000;
        appdata.settings['inputKeyMap'] = {
          'fl:${LogicalKeyboardKey.keyX.keyId}':
              InputAction.increaseScrollSpeed.name,
          'fl:${LogicalKeyboardKey.keyC.keyId}':
              InputAction.decreaseScrollSpeed.name,
          'fl:${LogicalKeyboardKey.keyP.keyId}': InputAction.back.name,
        };
        await tester.runAsync(() async {
          reader.onKeyEvent(down(LogicalKeyboardKey.keyX));
          await Future<void>.delayed(const Duration(milliseconds: 40));
        });
        expect(appdata.settings['autoScrollMsPerScreen'], 4900);
        await tester.runAsync(() async {
          reader.onKeyEvent(down(LogicalKeyboardKey.keyC));
          await Future<void>.delayed(const Duration(milliseconds: 40));
        });
        expect(appdata.settings['autoScrollMsPerScreen'], 5000);
        // Unbound gamepad keys do nothing under a custom map.
        reader.onKeyEvent(down(LogicalKeyboardKey.gameButtonA));
        await tester.pump();
        expect(reader.page, 1);
        expect(tester.takeException(), isNull);
      } finally {
        appdata.settings['inputKeyMap'] = null;
        await closeReader(tester, history);
      }
    }
    // 4. Jump actions move by the configured count, clamped to the chapter.
    {
      final history = await openReader(tester);
      try {
        final dynamic reader = tester.state(find.byType(Reader));
        appdata.settings['inputJumpPageCount'] = 2;
        appdata.settings['inputKeyMap'] = {
          'fl:${LogicalKeyboardKey.keyJ.keyId}':
              InputAction.jumpForwardPages.name,
          'fl:${LogicalKeyboardKey.keyK.keyId}':
              InputAction.jumpBackwardPages.name,
        };
        reader.onKeyEvent(down(LogicalKeyboardKey.keyJ));
        await tester.pumpAndSettle();
        expect(reader.page, 3);
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 320)),
        );
        // Already at the chapter's last page: forward jump stays clamped.
        reader.onKeyEvent(down(LogicalKeyboardKey.keyJ));
        await tester.pumpAndSettle();
        expect(reader.page, 3);
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 320)),
        );
        reader.onKeyEvent(down(LogicalKeyboardKey.keyK));
        await tester.pumpAndSettle();
        expect(reader.page, 1);
        expect(tester.takeException(), isNull);
      } finally {
        appdata.settings['inputJumpPageCount'] = 10;
        appdata.settings['inputKeyMap'] = null;
        await closeReader(tester, history);
      }
    }
  });
}
