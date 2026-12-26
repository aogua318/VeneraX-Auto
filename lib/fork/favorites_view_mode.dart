/// Favorites-page view switch, independent from the global comic display mode.
///
/// [favoritesViewModeSetting] stores `auto`, `list` or `grid`; `auto` follows
/// the global `comicDisplayMode` (`detailed` / `brief`) as before so existing
/// users keep their configured layout until they toggle this page.
const favoritesViewModeSetting = 'favoritesViewMode';
const favoritesViewModeAuto = 'auto';
const favoritesViewModeList = 'list';
const favoritesViewModeGrid = 'grid';

String favoritesViewModeOf(Object? value) => switch (value) {
  favoritesViewModeList => favoritesViewModeList,
  favoritesViewModeGrid => favoritesViewModeGrid,
  _ => favoritesViewModeAuto,
};

/// Display mode understood by [ComicTile] / [SliverGridComics]:
/// `detailed` renders the list rows, `brief` renders the cover grid.
String effectiveFavoritesDisplayMode(
  Object? favoritesViewMode,
  Object? globalDisplayMode,
) => switch (favoritesViewModeOf(favoritesViewMode)) {
  favoritesViewModeList => 'detailed',
  favoritesViewModeGrid => 'brief',
  _ => globalDisplayMode == 'brief' ? 'brief' : 'detailed',
};

/// The explicit mode to store when the user toggles the favorites view.
String toggledFavoritesViewMode(
  Object? favoritesViewMode,
  Object? globalDisplayMode,
) =>
    effectiveFavoritesDisplayMode(favoritesViewMode, globalDisplayMode) ==
        'brief'
    ? favoritesViewModeList
    : favoritesViewModeGrid;
