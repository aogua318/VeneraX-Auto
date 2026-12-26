/// Fork continuous-mode next-page behavior settings and pure helpers.
const continuousNextPageModeSetting = 'continuousNextPageMode';
const continuousNextPageModePage = 'page';
const continuousNextPageModeDistance = 'distance';

const continuousScrollDistanceSetting = 'continuousScrollDistance';
const continuousScrollDistanceDefault = 50;
const continuousScrollDistanceMin = 10;
const continuousScrollDistanceMax = 100;
const continuousScrollDistanceStep = 5;

String continuousNextPageModeOf(Object? value) =>
    value == continuousNextPageModeDistance
    ? continuousNextPageModeDistance
    : continuousNextPageModePage;

int continuousScrollDistanceOf(Object? value) =>
    (value is num ? value.round() : continuousScrollDistanceDefault).clamp(
      continuousScrollDistanceMin,
      continuousScrollDistanceMax,
    );

double continuousScrollDistancePixels(double viewportExtent, int percent) =>
    viewportExtent * continuousScrollDistanceOf(percent) / 100;

/// Where a fixed-distance turn lands along the scroll axis.
///
/// [reachedBoundary] reports that this turn ends at (or is already at) the
/// scroll boundary, so the caller can switch chapter or book.
({double target, bool reachedBoundary}) continuousDistanceScrollTarget({
  required double currentPixels,
  required double viewportExtent,
  required int percent,
  required bool forward,
  required double minScrollExtent,
  required double maxScrollExtent,
}) {
  final distance = continuousScrollDistancePixels(viewportExtent, percent);
  final raw = currentPixels + (forward ? distance : -distance);
  final target = raw.clamp(minScrollExtent, maxScrollExtent).toDouble();
  final boundary = forward
      ? target >= maxScrollExtent - 0.5
      : target <= minScrollExtent + 0.5;
  return (target: target, reachedBoundary: boundary);
}
