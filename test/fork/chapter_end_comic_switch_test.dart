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

const _sourceKey = 'fork_chapter_end_switch_test';
const _comicId = 'switch-current';
const _prevComicId = 'switch-prev';
const _nextComicId = 'switch-next';
const _folder = 'Switch Shelf';
const _chapters = ComicChapters({'ep1': 'Chapter 1', 'ep2': 'Chapter 2'});
const _targetChapters = ComicChapters({'t1': 'Target 1', 't2': 'Target 2'});
const _pageCounts = {'ep1': 2, 'ep2': 3};
const _colors = [Color(0xFFF44336), Color(0xFF4CAF50)];

List<String> _currentImages(String ep) => [
  for (var page = 1; page <= _pageCounts[ep]!; page++)
    'file://switch-current-$ep-$page.png',
];

List<String> _targetImages(String cid, String ep) => [
  for (var page = 1; page <= 4; page++) 'file://switch-$cid-$ep-$page.png',
];

String? failingComicId;

ComicSource _source() => ComicSource(
  'Chapter end switch test',
  _sourceKey,
  null,
  null,
  null,
  null,
  const [],
  null,
  null,
  (id) async {
    if (id == failingComicId) {
      return const Res.error('Load failed');
    }
    final chapters = id == _comicId ? _chapters : _targetChapters;
    return Res(
      ComicDetails.fromJson({
        'title': 'Comic $id',
        'cover': 'https://switch.invalid/$id.png',
        'comicId': id,
        'sourceKey': _sourceKey,
        'tags': <String, List<String>>{},
        'chapters': chapters.toJson(),
      }),
    );
  },
  null,
  (id, ep) async {
    if (ep == 't1' || ep == 't2') {
      return Res(_targetImages(id, ep!));
    }
    return Res(_currentImages(ep!));
  },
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
  var openCount = 0;

  setUpAll(() async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    temp = Directory.systemTemp.createTempSync('fork-chapter-end-switch-');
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
    int initialChapter = 1,
    int initialPage = 1,
    String mode = 'galleryLeftToRight',
  }) async {
    for (final entry in <String, dynamic>{
      'language': 'en-US',
      'readerMode': mode,
      'adaptiveReading': false,
      'showChapterComments': false,
      'enableContinuousChapterReading': false,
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
      'autoPageTurningInterval': 1,
      'autoScrollMsPerScreen': 500,
      'autoScrollOnChapterEnd': 'nextChapter',
      'autoScrollResumeAfterTouch': false,
      'enableTapToTurnPages': false,
      'newFavoriteAddTo': 'end',
    }.entries) {
      appdata.settings[entry.key] = entry.value;
    }
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final source = _source();
    ComicSourceManager().add(source);
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawColor(_colors[0], ui.BlendMode.src);
    final picture = recorder.endRecording();
    final pixels = await tester.runAsync(() => picture.toImage(430, 900));
    picture.dispose();
    void cache(String cid, String eid, List<String> images) {
      for (var page = 1; page <= images.length; page++) {
        for (final resize in [false, true]) {
          final provider = ReaderImageProvider(
            images[page - 1],
            _sourceKey,
            cid,
            eid,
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

    for (final entry in _pageCounts.entries) {
      cache(_comicId, entry.key, _currentImages(entry.key));
    }
    for (final cid in [_prevComicId, _nextComicId]) {
      for (final ep in ['t1', 't2']) {
        cache(cid, ep, _targetImages(cid, ep));
      }
    }
    pixels!.dispose();

    final history = History.fromMap({
      'id': _comicId,
      'type': source.intKey,
      'title': 'Switch current',
      'ep': initialChapter,
      'page': initialPage,
    });
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        key: ValueKey('switch-app-${openCount++}'),
        navigatorKey: navigatorKey,
        builder: (context, child) =>
            Material(type: MaterialType.transparency, child: child!),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                key: const ValueKey('open-reader'),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => Reader(
                        type: ComicType(source.intKey),
                        cid: _comicId,
                        name: 'Switch current',
                        chapters: _chapters,
                        history: history,
                        initialChapter: initialChapter,
                        initialPage: initialPage,
                        author: '',
                        tags: const [],
                      ),
                    ),
                  );
                },
                child: const Text('open-reader'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('open-reader')));
    for (var frame = 0; frame < 10; frame++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(Reader), findsOneWidget);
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

  testWidgets('chapter end switches to the adjacent favorite comic', (
    tester,
  ) async {
    final source = _source();
    ComicSourceManager().add(source);
    final type = ComicType(source.intKey);
    final favorites = LocalFavoritesManager();
    if (!favorites.existsFolder(_folder)) favorites.createFolder(_folder);
    for (final entry in {
      _prevComicId: 'Prev',
      _comicId: 'Current',
      _nextComicId: 'Next',
    }.entries) {
      favorites.addComic(
        _folder,
        FavoriteItem(
          id: entry.key,
          name: entry.value,
          coverPath: '',
          author: '',
          type: type,
          tags: const [],
        ),
      );
    }
    ComicSourceManager().remove(_sourceKey);

    // 1. A comic with a next chapter turns the chapter, never the comic.
    {
      final history = await openReader(tester);
      try {
        final dynamic reader = tester.state(find.byType(Reader));
        expect(reader.chapter, 1);
        expect(reader.toNextChapterOrComic(), isTrue);
        await tester.pumpAndSettle();
        expect(reader.chapter, 2);
        expect(tester.widget<Reader>(find.byType(Reader)).cid, _comicId);
        expect(tester.takeException(), isNull);
      } finally {
        await closeReader(tester, history);
      }
    }

    // 2. Last chapter -> next favorite comic, restoring its history progress
    // and replacing the reader route (back returns to the previous page).
    {
      HistoryManager().addHistory(
        History.fromMap({
          'id': _nextComicId,
          'type': type.value,
          'title': 'Comic $_nextComicId',
          'ep': 2,
          'page': 3,
        }),
      );
      final history = await openReader(tester, initialChapter: 2);
      try {
        final dynamic reader = tester.state(find.byType(Reader));
        expect(reader.chapter, 2);
        expect(reader.toNextChapterOrComic(), isTrue);
        // Re-entry while switching is ignored.
        expect(reader.toNextChapterOrComic(), isFalse);
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        final nextWidget = tester.widget<Reader>(find.byType(Reader));
        expect(nextWidget.cid, _nextComicId);
        expect(nextWidget.initialChapter, 2);
        expect(nextWidget.initialPage, 3);
        expect(nextWidget.name, 'Comic $_nextComicId');
        // Replacement kept the page before the reader underneath.
        final navigator = Navigator.of(tester.element(find.byType(Reader)));
        navigator.pop();
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('open-reader')), findsOneWidget);
        expect(tester.takeException(), isNull);
      } finally {
        await closeReader(tester, history);
      }
    }

    // 3. First chapter -> previous favorite comic, starting from chapter 1
    // page 1 when the target has no history.
    {
      final history = await openReader(tester, initialChapter: 1);
      try {
        final dynamic reader = tester.state(find.byType(Reader));
        expect(reader.page, 1);
        expect(reader.toFirstPageOrPrevChapter(), isTrue);
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        final prevWidget = tester.widget<Reader>(find.byType(Reader));
        expect(prevWidget.cid, _prevComicId);
        expect(prevWidget.initialChapter, 1);
        expect(prevWidget.initialPage, 1);
        expect(tester.takeException(), isNull);
      } finally {
        await closeReader(tester, history);
      }
    }

    // 4. Load failure stays in the current reader; retry can succeed.
    {
      final history = await openReader(tester, initialChapter: 2);
      try {
        final dynamic reader = tester.state(find.byType(Reader));
        failingComicId = _nextComicId;
        expect(reader.toNextChapterOrComic(), isTrue);
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(tester.widget<Reader>(find.byType(Reader)).cid, _comicId);
        failingComicId = null;
        expect(reader.toNextChapterOrComic(), isTrue);
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(tester.widget<Reader>(find.byType(Reader)).cid, _nextComicId);
        expect(tester.takeException(), isNull);
      } finally {
        failingComicId = null;
        await closeReader(tester, history);
      }
    }

    // 5. Timed auto page turning at the book end still stops without switching
    // comics, while nextChapter auto scroll at the chapter end switches.
    {
      final history = await openReader(
        tester,
        initialChapter: 2,
        initialPage: 3,
      );
      try {
        appdata.settings['autoPageTurningMode'] = 'page';
        final dynamic reader = tester.state(find.byType(Reader));
        reader.toggleAutoPageTurning();
        for (var i = 0; i < 20; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(reader.autoPageTurning, isFalse);
        expect(tester.widget<Reader>(find.byType(Reader)).cid, _comicId);
      } finally {
        await closeReader(tester, history);
      }
    }
    {
      final history = await openReader(
        tester,
        initialChapter: 2,
        mode: 'continuousTopToBottom',
      );
      try {
        final dynamic reader = tester.state(find.byType(Reader));
        reader.toggleAutoPageTurning();
        bool switchedToNext() => tester
            .widgetList<Reader>(find.byType(Reader))
            .any((reader) => reader.cid == _nextComicId);
        for (var i = 0; i < 80; i++) {
          await tester.pump(const Duration(milliseconds: 100));
          if (switchedToNext()) break;
        }
        expect(switchedToNext(), isTrue);
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull);
      } finally {
        await closeReader(tester, history);
      }
    }
  });
}
