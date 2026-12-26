import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:venera/fork/hardware_keys.dart';

void main() {
  test('android key codes map to Flutter logical keys', () {
    expect(
      HardwareKeyEvent.parse('gamepad:96')!.key,
      LogicalKeyboardKey.gameButtonA,
    );
    expect(
      HardwareKeyEvent.parse('gamepad:105')!.key,
      LogicalKeyboardKey.gameButtonRight2,
    );
    expect(
      HardwareKeyEvent.parse('dpad:20')!.key,
      LogicalKeyboardKey.arrowDown,
    );
    expect(
      HardwareKeyEvent.parse('media:85')!.key,
      LogicalKeyboardKey.mediaPlayPause,
    );
    expect(
      HardwareKeyEvent.parse('media:130')!.key,
      LogicalKeyboardKey.mediaRecord,
    );
  });

  test('payload parses source, code and repeat flag', () {
    final down = HardwareKeyEvent.parse('gamepad:96')!;
    expect(down.source, 'gamepad');
    expect(down.androidKeyCode, 96);
    expect(down.repeat, isFalse);
    final repeat = HardwareKeyEvent.parse('gamepad:96:repeat')!;
    expect(repeat.repeat, isTrue);
    expect(HardwareKeyEvent.parse(null), isNull);
    expect(HardwareKeyEvent.parse('broken'), isNull);
    expect(HardwareKeyEvent.parse('gamepad:abc'), isNull);
  });

  test('converted events are down or repeat with the logical key', () {
    final down = HardwareKeyEvent.parse('gamepad:96')!.toKeyEvent();
    expect(down, isA<KeyDownEvent>());
    expect(down.logicalKey, LogicalKeyboardKey.gameButtonA);
    final repeat = HardwareKeyEvent.parse(
      'gamepad:96:repeat',
    )!.toKeyEvent();
    expect(repeat, isA<KeyRepeatEvent>());
    expect(repeat.logicalKey, LogicalKeyboardKey.gameButtonA);
  });

  test('unknown forwarded key codes stay distinct in the Android plane', () {
    final key = HardwareKeyEvent.parse('media:129')!.key;
    expect(key.keyId & 0xffffffff, 129);
  });
}
