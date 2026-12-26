import 'package:flutter_test/flutter_test.dart';
import 'package:venera/foundation/auto_page_turning.dart';
import 'package:venera/fork/auto_scroll.dart';

void main() {
  test('auto scroll defaults and bounds follow the fork contract', () {
    expect(autoScrollMsPerScreenOf(null), 5000);
    expect(autoScrollMsPerScreenOf('fast'), 5000);
    expect(autoScrollMsPerScreenOf(5000), 5000);
    expect(autoScrollMsPerScreenOf(100), 100);
    expect(autoScrollMsPerScreenOf(600000), 600000);
    expect(autoScrollMsPerScreenOf(50), 100);
    expect(autoScrollMsPerScreenOf(900000), 600000);
  });

  test('key speed changes step by 100 ms and clamp at both ends', () {
    expect(adjustAutoScrollMsPerScreen(5000, -100), 4900);
    expect(adjustAutoScrollMsPerScreen(5000, 100), 5100);
    expect(adjustAutoScrollMsPerScreen(100, -100), 100);
    expect(adjustAutoScrollMsPerScreen(600000, 100), 600000);
  });

  test('custom values snap to 100 ms steps and clamp', () {
    expect(snapAutoScrollMsPerScreen(100), 100);
    expect(snapAutoScrollMsPerScreen(149), 100);
    expect(snapAutoScrollMsPerScreen(150), 200);
    expect(snapAutoScrollMsPerScreen(1000), 1000);
    expect(snapAutoScrollMsPerScreen(599990), 600000);
    expect(snapAutoScrollMsPerScreen(900000), 600000);
  });

  test('chapter end option only accepts stop or nextChapter', () {
    expect(autoScrollOnChapterEndOf(null), autoScrollOnChapterEndStop);
    expect(autoScrollOnChapterEndOf('stop'), autoScrollOnChapterEndStop);
    expect(
      autoScrollOnChapterEndOf('nextChapter'),
      autoScrollOnChapterEndNextChapter,
    );
    expect(autoScrollOnChapterEndOf('other'), autoScrollOnChapterEndStop);
  });

  test('speed is one viewport length per configured screen time', () {
    expect(autoScrollPixelsPerMillisecond(800, 5000), closeTo(0.16, 1e-9));
    expect(autoScrollPixelsPerSecond(800, 5000), closeTo(160, 1e-9));
    expect(autoScrollPixelsPerSecond(1000, 1000), closeTo(1000, 1e-9));
    expect(autoScrollPixelsPerSecond(1000, 100), closeTo(10000, 1e-9));
  });

  test('frame rate does not change the distance travelled per second', () {
    double travel(int fps) {
      final speed = autoScrollPixelsPerSecond(800, 5000);
      var carry = 0.0;
      var total = 0.0;
      for (var frame = 0; frame < fps; frame++) {
        final (step, next) = autoScrollStep(speed / fps, carry, 2.75);
        carry = next;
        total += step;
      }
      return total;
    }

    expect(travel(60), closeTo(160, 0.5));
    expect(travel(120), closeTo(160, 0.5));
    expect(travel(45), closeTo(160, 0.5));
  });
}
