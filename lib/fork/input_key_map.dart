import 'package:flutter/services.dart';
import 'package:venera/foundation/appdata.dart';
import 'package:venera/foundation/shortcuts.dart';

/// Reader actions a peripheral key (gamepad, DPAD, keyboard or media key) can
/// trigger.
const inputJumpPageCountSetting = 'inputJumpPageCount';
const inputJumpPageCountDefault = 10;
const inputJumpPageCountMin = 1;
const inputJumpPageCountMax = 999;

int inputJumpPageCountOf(Object? value) =>
    (value is num ? value.round() : inputJumpPageCountDefault).clamp(
      inputJumpPageCountMin,
      inputJumpPageCountMax,
    );

enum InputAction {
  nextPage('Next page'),
  prevPage('Previous page'),
  jumpForwardPages('Jump forward by pages'),
  jumpBackwardPages('Jump backward by pages'),
  nextChapter('Next chapter'),
  prevChapter('Previous chapter'),
  firstPageOrPrevChapter('First page or previous chapter'),
  lastPageOrNextChapter('Last page or next chapter'),
  toggleAutoScroll('Toggle auto scroll'),
  increaseScrollSpeed('Speed up auto scroll'),
  decreaseScrollSpeed('Slow down auto scroll'),
  confirm('Confirm'),
  back('Back');

  const InputAction(this.title);

  /// English source string, translated with `.tl` at the call site.
  final String title;

  static InputAction? fromName(Object? name) {
    if (name is! String) return null;
    for (final action in values) {
      if (action.name == name) return action;
    }
    return null;
  }
}

/// Serializes a logical key as the setting key `fl:<LogicalKeyboardKey.keyId>`.
String inputKeySpec(LogicalKeyboardKey key) => 'fl:${key.keyId}';

LogicalKeyboardKey? logicalKeyFromSpec(String spec) {
  if (!spec.startsWith('fl:')) return null;
  final id = int.tryParse(spec.substring(3));
  if (id == null) return null;
  return LogicalKeyboardKey.findKeyByKeyId(id) ?? LogicalKeyboardKey(id);
}

String inputKeyLabel(String spec) {
  final key = logicalKeyFromSpec(spec);
  if (key == null) return spec;
  return KeyBinding.keyLabel(key);
}

/// Default peripheral bindings. DPAD directions share Flutter's arrow logical
/// keys; gamepad buttons use Flutter's gameButton keys.
Map<String, InputAction> defaultInputKeyBindings() => {
  inputKeySpec(LogicalKeyboardKey.gameButtonA): InputAction.nextPage,
  inputKeySpec(LogicalKeyboardKey.gameButtonB): InputAction.prevPage,
  inputKeySpec(LogicalKeyboardKey.gameButtonRight1): InputAction.nextPage,
  inputKeySpec(LogicalKeyboardKey.gameButtonLeft1): InputAction.prevPage,
  inputKeySpec(LogicalKeyboardKey.gameButtonRight2): InputAction.nextChapter,
  inputKeySpec(LogicalKeyboardKey.gameButtonLeft2): InputAction.prevChapter,
  inputKeySpec(LogicalKeyboardKey.gameButtonY): InputAction.toggleAutoScroll,
  inputKeySpec(LogicalKeyboardKey.mediaPlayPause): InputAction.toggleAutoScroll,
  inputKeySpec(LogicalKeyboardKey.arrowDown): InputAction.nextPage,
  inputKeySpec(LogicalKeyboardKey.arrowRight): InputAction.nextPage,
  inputKeySpec(LogicalKeyboardKey.arrowUp): InputAction.prevPage,
  inputKeySpec(LogicalKeyboardKey.arrowLeft): InputAction.prevPage,
};

/// Persistent map of `fl:<keyId>` → action name.
///
/// `null`/unset means the default bindings apply; a map (including `{}`)
/// replaces them, so removing every binding keeps the map empty instead of
/// restoring defaults.
abstract final class InputKeyStore {
  static const settingKey = 'inputKeyMap';

  static Map<String, InputAction> currentBindings() {
    final stored = appdata.settings[settingKey];
    if (stored is! Map) return defaultInputKeyBindings();
    final bindings = <String, InputAction>{};
    for (final entry in stored.entries) {
      final key = entry.key;
      final action = InputAction.fromName(entry.value);
      if (key is String && action != null) {
        bindings[key] = action;
      }
    }
    return bindings;
  }

  static InputAction? actionFor(LogicalKeyboardKey key) =>
      currentBindings()[inputKeySpec(key)];

  static List<String> keysFor(InputAction action) => [
    for (final entry in currentBindings().entries)
      if (entry.value == action) entry.key,
  ];

  static Map<String, String> _materialized() => {
    for (final entry in currentBindings().entries) entry.key: entry.value.name,
  };

  static Future<void> bind(String keySpec, InputAction action) {
    final map = _materialized();
    map[keySpec] = action.name;
    appdata.settings[settingKey] = map;
    return appdata.saveData();
  }

  static Future<void> unbind(String keySpec) {
    final map = _materialized()..remove(keySpec);
    appdata.settings[settingKey] = map;
    return appdata.saveData();
  }

  /// Returns to the built-in defaults by clearing the stored override.
  static Future<void> resetDefaults() {
    appdata.settings[settingKey] = null;
    return appdata.saveData();
  }
}

/// Coordinates the key-capture dialog with the reader's key handling.
abstract final class InputKeyCapture {
  static bool active = false;

  static String? _suppressedRepeatKey;
  static DateTime? _suppressedRepeatAt;

  /// A held key keeps emitting repeats after capture closes; ignore those
  /// until the next fresh press so binding a key does not also trigger it.
  static void suppressRepeats(String keySpec) {
    _suppressedRepeatKey = keySpec;
    _suppressedRepeatAt = DateTime.now();
  }

  static bool consumeSuppressedRepeat(
    String keySpec, {
    required bool isRepeat,
  }) {
    if (_suppressedRepeatKey != keySpec) return false;
    if (!isRepeat) {
      _suppressedRepeatKey = null;
      _suppressedRepeatAt = null;
      return false;
    }
    final at = _suppressedRepeatAt;
    if (at == null ||
        DateTime.now().difference(at) > const Duration(seconds: 3)) {
      _suppressedRepeatKey = null;
      _suppressedRepeatAt = null;
      return false;
    }
    return true;
  }
}
