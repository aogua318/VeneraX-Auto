import 'package:venera/foundation/comic_type.dart';
import 'package:venera/foundation/favorites.dart';

enum AdjacentFavoriteStatus { found, notInFavorites, atBoundary }

typedef AdjacentFavoriteResult = ({
  FavoriteItem? target,
  AdjacentFavoriteStatus status,
});

/// Finds the previous/next comic in the local favorites display order.
///
/// Only the first folder (in display order) containing the current comic is
/// considered; within it comics follow their `display_order`. A comic that is
/// not in any local folder, or is at the folder's edge, yields no target.
AdjacentFavoriteResult findAdjacentFavoriteComic({
  required List<String> folderNames,
  required List<FavoriteItem> Function(String folder) comicsInFolder,
  required String comicId,
  required ComicType comicType,
  required bool next,
}) {
  for (final folder in folderNames) {
    final comics = comicsInFolder(folder);
    final index = comics.indexWhere(
      (comic) => comic.id == comicId && comic.type == comicType,
    );
    if (index < 0) continue;
    final targetIndex = index + (next ? 1 : -1);
    if (targetIndex < 0 || targetIndex >= comics.length) {
      return (target: null, status: AdjacentFavoriteStatus.atBoundary);
    }
    return (target: comics[targetIndex], status: AdjacentFavoriteStatus.found);
  }
  return (target: null, status: AdjacentFavoriteStatus.notInFavorites);
}
