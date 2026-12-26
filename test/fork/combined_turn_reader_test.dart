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

const _sourceKey = 'fork_combined_turn_reader_test';
const _comicId = 'combined-turn-comic';
const _chapters = ComicChapters({'ep1': 'Chapter 1', 'ep2': 'Chapter 2'});
const _pageCounts = {'ep1': 3, 'ep2': 3};
const _colors = [Color(0xFFF44336), Color(0xFF4CAF50)];

List<String> _images(String ep) => [
  for (var page = 1; page <= _pageCounts[ep]!; page++)
    'file://combined-turn-$ep-$page.png',
];

ComicSource _source() => ComicSource(
  'Combined turn test',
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
    temp = Directory.systemTemp.createTempSync('fork-combined-turn-reader-');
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
      'title': 'Combined turn test',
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
            name: 'Combined turn test',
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

  testWidgets('combined first/last page and chapter turns', (tester) async {
    // 1. Page/chapter semantics in gallery mode.
    {
      final history = await openReader(
        tester,
        initialChapter: 2,
        initialPage: 2,
      );
      try {
        final dynamic reader = tester.state(find.byType(Reader));
        expect(reader.chapter, 2);
        expect(reader.page, 2);
        expect(reader.toFirstPageOrPrevChapter(), isTrue);
        await tester.pumpAndSettle();
        expect(reader.chapter, 2);
        expect(reader.page, 1);
        expect(reader.toFirstPageOrPrevChapter(), isTrue);
        await tester.pumpAndSettle();
        expect(reader.chapter, 1);
        expect(reader.page, 1);
        // Chapter switches share a 300 ms re-entry lock.
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 320)),
        );
        expect(reader.toLastPageOrNextChapter(), isTrue);
        await tester.pumpAndSettle();
        expect(reader.chapter, 1);
        expect(reader.page, 3);
        expect(reader.toLastPageOrNextChapter(), isTrue);
        await tester.pumpAndSettle();
        expect(reader.chapter, 2);
        expect(reader.page, 1);
        expect(tester.takeException(), isNull);
      } finally {
        await closeReader(tester, history);
      }
    }
    // 2. RTL bottom buttons swap first/last semantics.
    {
      final history = await openReader(
        tester,
        mode: 'galleryRightToLeft',
        initialChapter: 1,
        initialPage: 2,
      );
      try {
        final dynamic reader = tester.state(find.byType(Reader));
        final dynamic scaffold = tester.state(
          find.byWidgetPredicate(
            (widget) => widget.runtimeType.toString() == '_ReaderScaffold',
          ),
        );
        scaffold.openOrClose();
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.first_page));
        await tester.pumpAndSettle();
        expect(reader.chapter, 1);
        expect(reader.page, 3);
        await tester.tap(find.byIcon(Icons.first_page));
        await tester.pumpAndSettle();
        expect(reader.chapter, 2);
        expect(reader.page, 1);
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 320)),
        );
        await tester.tap(find.byIcon(Icons.last_page));
        await tester.pumpAndSettle();
        expect(reader.chapter, 1);
        expect(reader.page, 1);
        expect(tester.takeException(), isNull);
      } finally {
        await closeReader(tester, history);
      }
    }
    // 3. Continuous page mode uses the same combined logic.
    {
      final history = await openReader(
        tester,
        mode: 'continuousTopToBottom',
        initialChapter: 2,
        initialPage: 2,
      );
      try {
        final dynamic reader = tester.state(find.byType(Reader));
        expect(reader.toFirstPageOrPrevChapter(), isTrue);
        await tester.pumpAndSettle();
        expect(reader.page, 1);
        expect(reader.toLastPageOrNextChapter(), isTrue);
        await tester.pumpAndSettle();
        expect(reader.page, 3);
        expect(tester.takeException(), isNull);
      } finally {
        await closeReader(tester, history);
      }
    }
  });
}
