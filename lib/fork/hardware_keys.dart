import 'dart:async';

import 'package:flutter/services.dart';

const _kAndroidLogicalPlane = 0x01100000000;
const _kKeyValueMask = 0x000ffffffff;

/// Android key codes forwarded by `HardwareKeys.kt` mapped to the same logical
/// keys Flutter's Android embedding assigns.
LogicalKeyboardKey _logicalKeyForAndroid(int keyCode) {
  const fixed = <int, LogicalKeyboardKey>{
    19: LogicalKeyboardKey.arrowUp,
    20: LogicalKeyboardKey.arrowDown,
    21: LogicalKeyboardKey.arrowLeft,
    22: LogicalKeyboardKey.arrowRight,
    23: LogicalKeyboardKey.select,
    // Headset hook: play/pause on wired inline controls.
    79: LogicalKeyboardKey.mediaPlayPause,
    85: LogicalKeyboardKey.mediaPlayPause,
    86: LogicalKeyboardKey.mediaStop,
    87: LogicalKeyboardKey.mediaTrackNext,
    88: LogicalKeyboardKey.mediaTrackPrevious,
    89: LogicalKeyboardKey.mediaRewind,
    90: LogicalKeyboardKey.mediaFastForward,
    96: LogicalKeyboardKey.gameButtonA,
    97: LogicalKeyboardKey.gameButtonB,
    98: LogicalKeyboardKey.gameButtonC,
    99: LogicalKeyboardKey.gameButtonX,
    100: LogicalKeyboardKey.gameButtonY,
    101: LogicalKeyboardKey.gameButtonZ,
    102: LogicalKeyboardKey.gameButtonLeft1,
    103: LogicalKeyboardKey.gameButtonRight1,
    104: LogicalKeyboardKey.gameButtonLeft2,
    105: LogicalKeyboardKey.gameButtonRight2,
    106: LogicalKeyboardKey.gameButtonThumbLeft,
    107: LogicalKeyboardKey.gameButtonThumbRight,
    108: LogicalKeyboardKey.gameButtonStart,
    109: LogicalKeyboardKey.gameButtonSelect,
    110: LogicalKeyboardKey.gameButtonMode,
    126: LogicalKeyboardKey.mediaPlay,
    127: LogicalKeyboardKey.mediaPause,
    128: LogicalKeyboardKey.mediaClose,
    130: LogicalKeyboardKey.mediaRecord,
    188: LogicalKeyboardKey.gameButton1,
    189: LogicalKeyboardKey.gameButton2,
    190: LogicalKeyboardKey.gameButton3,
    191: LogicalKeyboardKey.gameButton4,
    192: LogicalKeyboardKey.gameButton5,
    193: LogicalKeyboardKey.gameButton6,
    194: LogicalKeyboardKey.gameButton7,
    195: LogicalKeyboardKey.gameButton8,
    196: LogicalKeyboardKey.gameButton9,
    197: LogicalKeyboardKey.gameButton10,
    198: LogicalKeyboardKey.gameButton11,
    199: LogicalKeyboardKey.gameButton12,
    200: LogicalKeyboardKey.gameButton13,
    201: LogicalKeyboardKey.gameButton14,
    202: LogicalKeyboardKey.gameButton15,
    203: LogicalKeyboardKey.gameButton16,
  };
  return fixed[keyCode] ??
      LogicalKeyboardKey(_kAndroidLogicalPlane | (keyCode & _kKeyValueMask));
}

/// A key event forwarded by the Android `venera/keys` channel.
///
/// Payload format is `<source>:<androidKeyCode>`, optionally followed by
/// `:repeat` for held-key repeats.
class HardwareKeyEvent {
  const HardwareKeyEvent({
    required this.source,
    required this.androidKeyCode,
    required this.key,
    this.repeat = false,
  });

  final String source;
  final int androidKeyCode;
  final LogicalKeyboardKey key;
  final bool repeat;

  static HardwareKeyEvent? parse(Object? raw) {
    if (raw is! String) return null;
    final parts = raw.split(':');
    if (parts.length < 2) return null;
    final code = int.tryParse(parts[1]);
    if (code == null) return null;
    return HardwareKeyEvent(
      source: parts[0],
      androidKeyCode: code,
      key: _logicalKeyForAndroid(code),
      repeat: parts.length > 2 && parts[2] == 'repeat',
    );
  }

  KeyEvent toKeyEvent() {
    final physical = PhysicalKeyboardKey(key.keyId);
    final timeStamp = Duration(
      microseconds: DateTime.now().microsecondsSinceEpoch,
    );
    return repeat
        ? KeyRepeatEvent(
            physicalKey: physical,
            logicalKey: key,
            timeStamp: timeStamp,
          )
        : KeyDownEvent(
            physicalKey: physical,
            logicalKey: key,
            timeStamp: timeStamp,
          );
  }
}

class HardwareKeySubscription {
  HardwareKeySubscription(this._cancel);

  final void Function() _cancel;
  bool _cancelled = false;

  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    _cancel();
  }
}

/// Shared subscription to the Android `venera/keys` EventChannel.
///
/// Every listener shares one platform stream with reference counting, so a
/// listener leaving never cuts the stream for the others. The EventChannel
/// protocol (`listen`/`cancel` methods plus envelope messages on the channel
/// name) is handled directly so a missing native side never surfaces an
/// error in non-Android hosts or tests.
abstract final class HardwareKeyService {
  static const _channelName = 'venera/keys';
  static const _codec = StandardMethodCodec();
  static final _methods = MethodChannel(_channelName, _codec);
  static final _events = StreamController<HardwareKeyEvent>.broadcast();
  static int _listeners = 0;
  static bool _platformActive = false;
  static BinaryMessenger? _messenger;
  static int _generation = 0;

  static HardwareKeySubscription listen(
    void Function(HardwareKeyEvent event) onEvent,
  ) {
    _listeners++;
    if (!_platformActive) {
      _platformActive = true;
      unawaited(_startPlatformStream(++_generation));
    }
    final subscription = _events.stream.listen(onEvent);
    return HardwareKeySubscription(() {
      subscription.cancel();
      _listeners--;
      if (_listeners <= 0) {
        _listeners = 0;
        if (_platformActive) {
          _platformActive = false;
          _generation++;
          unawaited(_stopPlatformStream());
        }
      }
    });
  }

  static Future<void> _startPlatformStream(int generation) async {
    final messenger = ServicesBinding.instance.defaultBinaryMessenger;
    _messenger = messenger;
    messenger.setMessageHandler(_channelName, (reply) async {
      if (reply == null || generation != _generation) return null;
      try {
        final raw = _codec.decodeEnvelope(reply);
        final event = HardwareKeyEvent.parse(raw);
        if (event != null) _events.add(event);
      } catch (_) {}
      return null;
    });
    try {
      await _methods.invokeMethod<void>('listen');
    } catch (_) {
      // No native side (tests or non-Android hosts).
    }
    if (generation != _generation) {
      try {
        await _methods.invokeMethod<void>('cancel');
      } catch (_) {}
    }
  }

  static Future<void> _stopPlatformStream() async {
    _messenger?.setMessageHandler(_channelName, null);
    _messenger = null;
    try {
      await _methods.invokeMethod<void>('cancel');
    } catch (_) {}
  }
}
