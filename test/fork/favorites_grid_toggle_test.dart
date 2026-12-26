import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:venera/components/components.dart';
import 'package:venera/foundation/app.dart';
import 'package:venera/foundation/appdata.dart';
import 'package:venera/foundation/comic_type.dart';
import 'package:venera/foundation/favorites.dart';
import 'package:venera/foundation/history.dart';
import 'package:venera/fork/favorites_view_mode.dart';
import 'package:venera/pages/favorites/favorites_page.dart';
import 'package:venera/utils/translations.dart';

void main() {
  late Directory directory;
  const folder = 'Grid Toggle Folder';
  final manager = LocalFavoritesManager();

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await AppTranslation.init();
    directory = Directory.systemTemp.createTempSync('venera-fav-grid-');
    App.dataPath = directory.path;
    await appdata.init();
    await HistoryManager().init();
    await manager.init();
  });

  tearDownAll(() async {
    await appdata.saveData(false);
    manager.close();
    HistoryManager().close();
    App.mainNavigatorKey = null;
    directory.deleteSync(recursive: true);
  });

  setUp(() {
    appdata.settings['language'] = 'en-US';
    appdata.settings['comicDisplayMode'] = 'detailed';
    appdata.settings[favoritesViewModeSetting] = favoritesViewModeAuto;
    appdata.settings['onClickFavorite'] = 'viewDetail';
    appdata.settings['showFavoriteStatusOnTile'] = false;
    appdata.settings['showHistoryStatusOnTile'] = false;
    appdata.settings['showReadLaterStatusOnTile'] = false;
    appdata.settings['showCollectionStatusOnTile'] = false;
    appdata.settings['showPageCountOnTile'] = false;
    appdata.implicitData.clear();
    for (final existing in manager.folderNames) {
      if (manager.existsFolder(existing)) manager.deleteFolder(existing);
    }
    manager.createFolder(folder);
    var time = DateTime(2026, 1, 1);
    for (final name in ['Beta', 'Alpha', 'Gamma']) {
      manager.addComic(
        folder,
        FavoriteItem(
          id: name.toLowerCase(),
          name: name,
          coverPath: 'file://${File('assets/app_icon.png').absolute.path}',
          author: 'Author $name',
          type: const ComicType(1),
          tags: const [],
          favoriteTime: time,
        ),
      );
      time = time.add(const Duration(minutes: 1));
    }
    appdata.implicitData['favoriteFolder'] = {
      'name': folder,
      'isNetwork': false,
    };
    appdata.implicitData['local_favorites_sort'] = 'name';
  });

  Future<void> settleWrites(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 25));
    }
  }

  testWidgets(
    'favorites toggle switches between list and grid preserving sort',
    (tester) async {
      tester.view.physicalSize = const Size(900, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      App.mainNavigatorKey = App.rootNavigatorKey;
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: App.rootNavigatorKey,
          home: const Scaffold(body: FavoritesPage()),
        ),
      );
      await tester.pumpAndSettle();

      SliverGridComics grid() =>
          tester.widget<SliverGridComics>(find.byType(SliverGridComics));
      List<String> titles() => [
        for (final tile in tester.widgetList<ComicTile>(find.byType(ComicTile)))
          tile.comic.title,
      ];

      // Default follows the global detailed mode (fresh unchanged behavior).
      expect(grid().displayMode, 'detailed');
      expect(find.byTooltip('Switch to grid view'), findsOneWidget);
      expect(titles(), ['Alpha', 'Beta', 'Gamma']);
      final detailedRects = [
        for (final element in find.byType(ComicTile).evaluate())
          tester.getRect(find.byWidget(element.widget)),
      ];
      // Detailed rows stack vertically.
      expect(detailedRects[0].top, lessThan(detailedRects[1].top));
      expect(detailedRects[0].left, closeTo(detailedRects[1].left, 1));

      await tester.runAsync(() async {
        await tester.tap(find.byTooltip('Switch to grid view'));
        await Future<void>.delayed(const Duration(milliseconds: 60));
      });
      await tester.pumpAndSettle();
      expect(appdata.settings[favoritesViewModeSetting], 'grid');
      expect(appdata.settings['comicDisplayMode'], 'detailed');
      expect(grid().displayMode, 'brief');
      expect(find.byTooltip('Switch to list view'), findsOneWidget);
      // Existing sorting is preserved in the grid.
      expect(titles(), ['Alpha', 'Beta', 'Gamma']);
      final gridRects = [
        for (final element in find.byType(ComicTile).evaluate())
          tester.getRect(find.byWidget(element.widget)),
      ];
      // Grid tiles share a row and advance horizontally.
      expect(gridRects[0].top, closeTo(gridRects[1].top, 2));
      expect(gridRects[0].left, lessThan(gridRects[1].left));

      await tester.runAsync(() async {
        await tester.tap(find.byTooltip('Switch to list view'));
        await Future<void>.delayed(const Duration(milliseconds: 60));
      });
      await tester.pumpAndSettle();
      expect(appdata.settings[favoritesViewModeSetting], 'list');
      expect(grid().displayMode, 'detailed');
      expect(titles(), ['Alpha', 'Beta', 'Gamma']);
      await tester.pumpWidget(const SizedBox.shrink());
      await settleWrites(tester);
      expect(tester.takeException(), isNull);
    },
  );
}
