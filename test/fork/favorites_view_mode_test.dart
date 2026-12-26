import 'package:flutter_test/flutter_test.dart';
import 'package:venera/fork/favorites_view_mode.dart';

void main() {
  test('auto mode follows the global comic display mode', () {
    expect(effectiveFavoritesDisplayMode(null, 'detailed'), 'detailed');
    expect(effectiveFavoritesDisplayMode(null, 'brief'), 'brief');
    expect(effectiveFavoritesDisplayMode('auto', 'brief'), 'brief');
  });

  test('list and grid explicitly override the global mode', () {
    expect(effectiveFavoritesDisplayMode('list', 'brief'), 'detailed');
    expect(effectiveFavoritesDisplayMode('grid', 'detailed'), 'brief');
    expect(effectiveFavoritesDisplayMode('unknown', 'detailed'), 'detailed');
  });

  test('toggle stores the opposite explicit mode', () {
    expect(toggledFavoritesViewMode('auto', 'detailed'), 'grid');
    expect(toggledFavoritesViewMode('auto', 'brief'), 'list');
    expect(toggledFavoritesViewMode('grid', 'brief'), 'list');
    expect(toggledFavoritesViewMode('list', 'detailed'), 'grid');
  });
}
