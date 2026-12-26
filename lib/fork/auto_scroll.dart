/// Fork auto-scroll settings and pure helpers.
///
/// Smooth scrolling speed is stored as milliseconds per full screen along the
/// scroll axis, so the pace reads the same on a phone and a tablet.
const autoScrollMsPerScreenSetting = 'autoScrollMsPerScreen';
const autoScrollMsPerScreenDefault = 5000;
const autoScrollMsPerScreenMin = 100;
const autoScrollMsPerScreenMax = 600000;
const autoScrollMsPerScreenSliderMin = 1000;
const autoScrollMsPerScreenSliderMax = 60000;
const autoScrollMsPerScreenStep = 100;

const autoScrollOnChapterEndSetting = 'autoScrollOnChapterEnd';
const autoScrollOnChapterEndStop = 'stop';
const autoScrollOnChapterEndNextChapter = 'nextChapter';

const autoScrollResumeAfterTouchSetting = 'autoScrollResumeAfterTouch';

int autoScrollMsPerScreenOf(Object? value) =>
    (value is num ? value.round() : autoScrollMsPerScreenDefault).clamp(
      autoScrollMsPerScreenMin,
      autoScrollMsPerScreenMax,
    );

int adjustAutoScrollMsPerScreen(int currentMs, int deltaMs) =>
    (currentMs + deltaMs).clamp(
      autoScrollMsPerScreenMin,
      autoScrollMsPerScreenMax,
    );

int snapAutoScrollMsPerScreen(num value) {
  final snapped =
      (value / autoScrollMsPerScreenStep).round() * autoScrollMsPerScreenStep;
  return snapped.clamp(autoScrollMsPerScreenMin, autoScrollMsPerScreenMax);
}

String autoScrollOnChapterEndOf(Object? value) =>
    value == autoScrollOnChapterEndNextChapter
    ? autoScrollOnChapterEndNextChapter
    : autoScrollOnChapterEndStop;

double autoScrollPixelsPerMillisecond(double viewportExtent, int msPerScreen) =>
    viewportExtent / msPerScreen;

/// Logical pixels per second for [viewportExtent] and [msPerScreen].
double autoScrollPixelsPerSecond(double viewportExtent, int msPerScreen) =>
    viewportExtent * 1000 / msPerScreen;
