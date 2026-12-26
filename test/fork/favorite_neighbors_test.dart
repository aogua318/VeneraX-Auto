import 'package:flutter_test/flutter_test.dart';
import 'package:venera/foundation/comic_type.dart';
import 'package:venera/foundation/favorites.dart';
import 'package:venera/fork/favorite_neighbors.dart';

FavoriteItem _item(String id, {ComicType type = const ComicType(1)}) =>
    FavoriteItem(
      id: id,
      name: id,
      coverPath: '',
      author: '',
      type: type,
      tags: const [],
    );

void main() {
  final a = _item('a');
  final b = _item('b');
  final c = _item('c');
  final d = _item('d');
  Map<String, List<FavoriteItem>> shelf() => {
    'Second': [d],
    'First': [a, b, c],
  };

  AdjacentFavoriteResult find(String id, {required bool next}) =>
      findAdjacentFavoriteComic(
        folderNames: ['Second', 'First'],
        comicsInFolder: (folder) => shelf()[folder] ?? const [],
        comicId: id,
        comicType: a.type,
        next: next,
      );

  test('adjacent comics follow folder and display order', () {
    expect(find('b', next: true).target, c);
    expect(find('b', next: false).target, a);
    expect(find('b', next: true).status, AdjacentFavoriteStatus.found);
  });

  test('first and last comics of the folder are boundaries', () {
    final first = find('a', next: false);
    expect(first.target, isNull);
    expect(first.status, AdjacentFavoriteStatus.atBoundary);
    final last = find('c', next: true);
    expect(last.target, isNull);
    expect(last.status, AdjacentFavoriteStatus.atBoundary);
  });

  test('first folder containing the comic wins', () {
    // c also exists in "Second" (later folder), but "First" comes first and
    // decides the neighbor.
    final result = find('c', next: true);
    expect(result.target, isNull);
    expect(result.status, AdjacentFavoriteStatus.atBoundary);
  });

  test('comic outside local favorites does not switch', () {
    final result = find('missing', next: true);
    expect(result.target, isNull);
    expect(result.status, AdjacentFavoriteStatus.notInFavorites);
  });

  test('same id on another type is not the current comic', () {
    final result = findAdjacentFavoriteComic(
      folderNames: ['First'],
      comicsInFolder: (_) => [a, b],
      comicId: 'b',
      comicType: const ComicType(2),
      next: true,
    );
    expect(result.status, AdjacentFavoriteStatus.notInFavorites);
  });
}
