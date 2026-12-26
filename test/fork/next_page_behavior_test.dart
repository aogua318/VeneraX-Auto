import 'package:flutter_test/flutter_test.dart';
import 'package:venera/fork/next_page_behavior.dart';

void main() {
  test('continuous next page mode only accepts page or distance', () {
    expect(continuousNextPageModeOf(null), continuousNextPageModePage);
    expect(continuousNextPageModeOf('page'), continuousNextPageModePage);
    expect(
      continuousNextPageModeOf('distance'),
      continuousNextPageModeDistance,
    );
    expect(continuousNextPageModeOf('other'), continuousNextPageModePage);
  });

  test('scroll distance defaults to 50 and clamps to 10-100', () {
    expect(continuousScrollDistanceOf(null), 50);
    expect(continuousScrollDistanceOf('x'), 50);
    expect(continuousScrollDistanceOf(10), 10);
    expect(continuousScrollDistanceOf(100), 100);
    expect(continuousScrollDistanceOf(3), 10);
    expect(continuousScrollDistanceOf(150), 100);
    expect(continuousScrollDistancePixels(900, 50), closeTo(450, 1e-9));
    expect(continuousScrollDistancePixels(900, 100), closeTo(900, 1e-9));
  });

  test('distance turn target clamps and reports the boundary', () {
    final mid = continuousDistanceScrollTarget(
      currentPixels: 0,
      viewportExtent: 900,
      percent: 50,
      forward: true,
      minScrollExtent: 0,
      maxScrollExtent: 2700,
    );
    expect(mid.target, 450);
    expect(mid.reachedBoundary, isFalse);

    final end = continuousDistanceScrollTarget(
      currentPixels: 2500,
      viewportExtent: 900,
      percent: 50,
      forward: true,
      minScrollExtent: 0,
      maxScrollExtent: 2700,
    );
    expect(end.target, 2700);
    expect(end.reachedBoundary, isTrue);

    final start = continuousDistanceScrollTarget(
      currentPixels: 200,
      viewportExtent: 900,
      percent: 50,
      forward: false,
      minScrollExtent: 0,
      maxScrollExtent: 2700,
    );
    expect(start.target, 0);
    expect(start.reachedBoundary, isTrue);
  });
}
