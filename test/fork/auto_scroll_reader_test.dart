import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:venera/foundation/app.dart';
import 'package:venera/foundation/appdata.dart';
import 'package:venera/foundation/comic_source/comic_source.dart';
import 'package:venera/foundation/comic_type.dart';
import 'package:venera/foundation/favorites.dart';
import 'package:venera/foundation/history.dart';
import 'package:venera/foundation/image_provider/reader_image.dart';
import 'package:venera/foundation/js_engine.dart';
import 'package:venera/foundation/local.dart';
import 'package:venera/foundation/res.dart';
import 'package:venera/pages/reader/reader.dart';
import 'package:venera/utils/translations.dart';

const _sourceKey = 'fork_auto_scroll_reader_test';
const _comicId = 'auto-scroll-comic';
const _chapters = ComicChapters({'ep1': 'Chapter 1', 'ep2': 'Chapter 2'});
const _pageCounts = {'ep1': 3, 'ep2': 3};
const _colors = [Color(0xFFF44336), Color(0xFF4CAF50)];

List<String> _images(String ep) => [
  for (var page = 1; page <= _pageCounts[ep]!; page++)
    'file://auto-scroll-$ep-$page.png',
];

ComicSource _source() => ComicSource(
  'Auto scroll test',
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
    temp = Directory.systemTemp.createTempSync('fork-auto-scroll-reader-');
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

  Future<History> openReader(WidgetTester tester) async {
    for (final entry in <String, dynamic>{
      'language': 'en-US',
      'readerMode': 'continuousTopToBottom',
      'adaptiveReading': false,
      'showChapterComments': false,
      'enableContinuousChapterReading': true,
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
      'title': 'Auto scroll test',
      'ep': 1,
      'page': 1,
    });
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: App.rootNavigatorKey,
        home: Scaffold(
          body: Reader(
            type: ComicType(source.intKey),
            cid: _comicId,
            name: 'Auto scroll test',
            chapters: _chapters,
            history: history,
            initialChapter: 1,
            initialPage: 1,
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

  testWidgets('auto scroll chapter end and touch behavior', (tester) async {
    // 1. Default stop mode halts at the chapter end, even with the seamless
    // next chapter preloaded.
    {
      final history = await openReader(tester);
      try {
        final dynamic reader = tester.state(find.byType(Reader));
        final dynamic view = tester.state(
          find.byWidgetPredicate(
            (widget) => widget.runtimeType.toString() == '_ContinuousMode',
          ),
        );
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        reader.toggleAutoPageTurning();
        expect(reader.autoPageTurning, isTrue);
        for (var i = 0; i < 80; i++) {
          await tester.pump(const Duration(milliseconds: 100));
          if (!reader.autoPageTurning) break;
        }
        final position = (view.scrollController as ScrollController).position;
        // 3 pages of 900px in a 900px viewport: the last page's bottom edge
        // reaches the viewport bottom at 1800.
        expect(position.pixels, closeTo(1800, 1.0));
        expect(reader.autoPageTurning, isFalse);
        expect(reader.chapter, 1);
        expect(tester.takeException(), isNull);
      } finally {
        await closeReader(tester, history);
      }
    }
    // 2. Touch pauses at once; by default releasing switches auto scroll off.
    {
      final history = await openReader(tester);
      try {
        final dynamic reader = tester.state(find.byType(Reader));
        final dynamic view = tester.state(
          find.byWidgetPredicate(
            (widget) => widget.runtimeType.toString() == '_ContinuousMode',
          ),
        );
        reader.toggleAutoPageTurning();
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        final controller = view.scrollController as ScrollController;
        expect(controller.offset, greaterThan(0));
        final gesture = await tester.startGesture(const Offset(215, 450));
        await tester.pump(const Duration(milliseconds: 100));
        final pausedAt = controller.offset;
        await tester.pump(const Duration(milliseconds: 400));
        expect(controller.offset, closeTo(pausedAt, 0.5));
        await gesture.moveBy(const Offset(0, -40));
        await gesture.up();
        await tester.pump(const Duration(milliseconds: 700));
        expect(reader.autoPageTurning, isFalse);
        expect(tester.takeException(), isNull);
      } finally {
        await closeReader(tester, history);
      }
    }
    // 3. nextChapter continues into a preloaded next chapter.
    {
      final history = await openReader(tester);
      try {
        appdata.settings['autoScrollOnChapterEnd'] = 'nextChapter';
        final dynamic reader = tester.state(find.byType(Reader));
        reader.toggleAutoPageTurning();
        for (var i = 0; i < 120; i++) {
          await tester.pump(const Duration(milliseconds: 100));
          if (reader.chapter == 2 && i > 60) break;
        }
        expect(reader.chapter, 2);
        expect(tester.takeException(), isNull);
      } finally {
        await closeReader(tester, history);
      }
    }
    // 4. Speed keys step by 100 ms, honor the reader scope and clamp.
    {
      final history = await openReader(tester);
      try {
        final dynamic reader = tester.state(find.byType(Reader));
        appdata.settings['autoScrollMsPerScreen'] = 5000;
        appdata.settings.setEnabledDeviceSpecificSettings(true);
        appdata.settings.setEnabledComicSpecificSettings(
          _comicId,
          _sourceKey,
          true,
        );
        int comicSpeed() =>
            appdata.settings.getReaderSetting(
              _comicId,
              _sourceKey,
              'autoScrollMsPerScreen',
            )
            as int;
        await tester.runAsync(() async {
          reader.increaseScrollSpeed();
          await Future<void>.delayed(const Duration(milliseconds: 40));
        });
        await tester.pump();
        expect(comicSpeed(), 4900);
        expect(appdata.settings['autoScrollMsPerScreen'], 5000);
        await tester.runAsync(() async {
          reader.decreaseScrollSpeed();
          await Future<void>.delayed(const Duration(milliseconds: 40));
        });
        expect(comicSpeed(), 5000);
        await tester.runAsync(() async {
          reader.decreaseScrollSpeed();
          await Future<void>.delayed(const Duration(milliseconds: 40));
        });
        expect(comicSpeed(), 5100);
        appdata.settings.setReaderSetting(
          _comicId,
          _sourceKey,
          'autoScrollMsPerScreen',
          100,
        );
        await tester.runAsync(() async {
          reader.increaseScrollSpeed();
          await Future<void>.delayed(const Duration(milliseconds: 40));
        });
        expect(comicSpeed(), 100);
        appdata.settings.setReaderSetting(
          _comicId,
          _sourceKey,
          'autoScrollMsPerScreen',
          600000,
        );
        await tester.runAsync(() async {
          reader.decreaseScrollSpeed();
          await Future<void>.delayed(const Duration(milliseconds: 40));
        });
        expect(comicSpeed(), 600000);
        await tester.pump(const Duration(seconds: 3));
        expect(tester.takeException(), isNull);
      } finally {
        await closeReader(tester, history);
      }
    }
  });
}
