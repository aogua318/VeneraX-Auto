import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:venera/foundation/app.dart';
import 'package:venera/foundation/appdata.dart';
import 'package:venera/foundation/comic_cover_store.dart';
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

const _sourceKey = 'fork_current_page_cover_test';
const _comicId = 'cover-page-comic';
const _chapters = ComicChapters({'a': 'Chapter A', 'b': 'Chapter B'});
const _colors = [
  Color(0xFFF44336),
  Color(0xFF4CAF50),
  Color(0xFF2196F3),
  Color(0xFFFFC107),
  Color(0xFF9C27B0),
  Color(0xFF009688),
  Color(0xFFFF5722),
  Color(0xFF795548),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory temp;
  final pageKeys = <String, List<String>>{};
  final pagePaths = <String, List<String>>{};
  final pageBytes = <String, List<Uint8List>>{};

  setUpAll(() async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    temp = Directory.systemTemp.createTempSync('fork-current-page-cover-');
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

  ComicSource source() => ComicSource(
    'Current page cover test',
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
    (id, ep) async => Res(pageKeys[ep] ?? const <String>[]),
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

  Future<void> writePages(WidgetTester tester) async {
    await tester.runAsync(() async {
      var colorIndex = 0;
      for (final ep in ['a', 'b']) {
        final paths = <String>[];
        final bytes = <Uint8List>[];
        for (var page = 1; page <= 4; page++) {
          final recorder = ui.PictureRecorder();
          ui.Canvas(
            recorder,
          ).drawColor(_colors[colorIndex++], ui.BlendMode.src);
          final picture = recorder.endRecording();
          final image = await picture.toImage(120, 180);
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          image.dispose();
          picture.dispose();
          final file = File('${temp.path}/$ep-$page.png');
          final png = data!.buffer.asUint8List();
          await file.writeAsBytes(png, flush: true);
          paths.add(file.path);
          bytes.add(png);
        }
        pagePaths[ep] = paths;
        pageBytes[ep] = bytes;
        pageKeys[ep] = [for (final path in paths) 'file://$path'];
      }
    });
  }

  Future<dynamic> openReader(
    WidgetTester tester, {
    String mode = 'galleryLeftToRight',
    bool seamless = false,
    int initialChapter = 1,
    int initialPage = 1,
    int imagesPerPage = 1,
  }) async {
    for (final entry in <String, dynamic>{
      'language': 'en-US',
      'readerMode': mode,
      'adaptiveReading': false,
      'showChapterComments': false,
      'enableContinuousChapterReading': seamless,
      'readerScreenPicNumberForPortrait': imagesPerPage,
      'readerScreenPicNumberForLandscape': imagesPerPage,
      'showSingleImageOnFirstPage': false,
      'splitWidePages': 'off',
      'enableClockAndBatteryInfoInReader': false,
      'enableTurnPageByVolumeKey': false,
      'autoRemoveFromReadLater': false,
      'autoFullscreenOnRead': false,
      'enablePageAnimation': false,
      'limitImageWidth': false,
      'readerCenterPageOnTurn': false,
      'readerPageSpacing': 0.0,
      'preloadImageCount': 1,
      'enableTapToTurnPages': false,
    }.entries) {
      appdata.settings[entry.key] = entry.value;
    }
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final s = source();
    ComicSourceManager().add(s);
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawColor(_colors[0], ui.BlendMode.src);
    final picture = recorder.endRecording();
    final pixels = await tester.runAsync(() => picture.toImage(120, 180));
    picture.dispose();
    for (final ep in ['a', 'b']) {
      final images = pageKeys[ep]!;
      for (var page = 1; page <= images.length; page++) {
        for (final resize in [false, true]) {
          final provider = ReaderImageProvider(
            images[page - 1],
            _sourceKey,
            _comicId,
            ep,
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
    final history = History.fromMap({
      'id': _comicId,
      'type': s.intKey,
      'title': 'Cover test',
      'ep': initialChapter,
      'page': initialPage,
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Reader(
            type: ComicType(s.intKey),
            cid: _comicId,
            name: 'Cover test',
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
    for (var frame = 0; frame < 10; frame++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    return tester.state(find.byType(Reader));
  }

  Future<void> closeReader(
    WidgetTester tester,
    dynamic reader,
    History history,
  ) async {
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

  testWidgets('current page can be set as the comic cover', (tester) async {
    await writePages(tester);

    // 1. Gallery with two images per page takes the first image on the page.
    {
      final dynamic reader = await openReader(
        tester,
        initialPage: 3,
        imagesPerPage: 2,
      );
      try {
        expect(reader.page, 2);
        expect(reader.pageImageRange, (2, 4));
        final dynamic scaffold = tester.state(
          find.byWidgetPredicate(
            (widget) => widget.runtimeType.toString() == '_ReaderScaffold',
          ),
        );
        final entries = scaffold.buildMoreMenuEntries() as List;
        expect(
          entries.any((entry) => entry.text == 'Set current page as cover'),
          isTrue,
        );
        await tester.runAsync(() async {
          await scaffold.setCurrentPageAsCover();
          await Future<void>.delayed(const Duration(milliseconds: 80));
        });
        final ref = ComicCoverStore.reference(_sourceKey, _comicId);
        expect(ref, isNotNull);
        expect(
          ComicCoverStore.fileFor(ref!)!.readAsBytesSync(),
          pageBytes['a']![2],
        );
        expect(tester.takeException(), isNull);
      } finally {
        await closeReader(tester, reader, reader.history as History);
      }
    }

    // 2. Seamless continuous mode uses the page at the settled reading
    // position in the next loaded chapter.
    {
      final dynamic reader = await openReader(
        tester,
        mode: 'continuousTopToBottom',
        seamless: true,
        initialChapter: 1,
        initialPage: 3,
      );
      try {
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(reader.toNextPage(), isTrue);
        await tester.pumpAndSettle();
        expect(reader.toNextPage(), isTrue);
        await tester.pumpAndSettle();
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(reader.chapter, 2);
        expect(reader.page, 1);
        final dynamic scaffold = tester.state(
          find.byWidgetPredicate(
            (widget) => widget.runtimeType.toString() == '_ReaderScaffold',
          ),
        );
        await tester.runAsync(() async {
          await scaffold.setCurrentPageAsCover();
          await Future<void>.delayed(const Duration(milliseconds: 80));
        });
        final ref = ComicCoverStore.reference(_sourceKey, _comicId);
        expect(ref, isNotNull);
        expect(
          ComicCoverStore.fileFor(ref!)!.readAsBytesSync(),
          pageBytes['b']![0],
        );
        expect(tester.takeException(), isNull);
      } finally {
        await closeReader(tester, reader, reader.history as History);
      }
    }

    // 3. Failure keeps the previous cover.
    {
      final dynamic reader = await openReader(tester);
      try {
        final baseline = pageBytes['b']![1];
        await tester.runAsync(() async {
          await ComicCoverStore.setBytes(_sourceKey, _comicId, baseline);
          await Future<void>.delayed(const Duration(milliseconds: 80));
        });
        final refBefore = ComicCoverStore.reference(_sourceKey, _comicId);
        expect(refBefore, isNotNull);
        final pageFile = File(pagePaths['a']![0]);
        await tester.runAsync(
          () => pageFile.writeAsBytes([1, 2, 3], flush: true),
        );
        final dynamic scaffold = tester.state(
          find.byWidgetPredicate(
            (widget) => widget.runtimeType.toString() == '_ReaderScaffold',
          ),
        );
        await tester.runAsync(() async {
          await scaffold.setCurrentPageAsCover();
          await Future<void>.delayed(const Duration(milliseconds: 80));
        });
        expect(ComicCoverStore.reference(_sourceKey, _comicId), refBefore);
        expect(
          ComicCoverStore.fileFor(refBefore!)!.readAsBytesSync(),
          baseline,
        );
        expect(tester.takeException(), isNull);
      } finally {
        await closeReader(tester, reader, reader.history as History);
      }
    }
  });
}
