import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:venera/foundation/app.dart';
import 'package:venera/fork/hardware_keys.dart';
import 'package:venera/fork/input_key_map.dart';

/// Tracks reader routes currently on top so app-wide gamepad UI handling stays
/// out of the reader's own key mapping (and vice versa for overlays/dialogs
/// opened above the reader).
abstract final class ReaderInputScope {
  static final Map<Object, bool Function()> _registered = {};
  static final Set<Object> _manual = {};

  /// Registers an owner whose visibility is evaluated when a key arrives, so
  /// popup routes/dialogs above the reader (which do not trigger PageRoute
  /// observers) immediately hand keys to the app-wide focus handler.
  static void register(Object owner, bool Function() isActive) {
    _registered[owner] = isActive;
  }

  static void setActive(Object owner, bool active) {
    if (active) {
      _manual.add(owner);
    } else {
      _manual.remove(owner);
    }
  }

  static void remove(Object owner) {
    _registered.remove(owner);
    _manual.remove(owner);
  }

  /// Whether [route] is currently on top; falls back to [fallback] before the
  /// route is known.
  static bool routeIsActive(ModalRoute<dynamic>? route, bool fallback) =>
      route?.isCurrent ?? fallback;

  static bool get active {
    if (_manual.isNotEmpty) return true;
    for (final check in _registered.values) {
      try {
        if (check()) return true;
      } catch (_) {
        // An unmounted/disposed owner is simply inactive.
      }
    }
    return false;
  }
}

/// Focus/activate/back actions shared by the app-wide gamepad handler.
abstract final class GamepadFocus {
  static TraversalDirection? directionForKey(LogicalKeyboardKey key) =>
      switch (key) {
        LogicalKeyboardKey.arrowUp => TraversalDirection.up,
        LogicalKeyboardKey.arrowDown => TraversalDirection.down,
        LogicalKeyboardKey.arrowLeft => TraversalDirection.left,
        LogicalKeyboardKey.arrowRight => TraversalDirection.right,
        _ => null,
      };

  static bool get isEditingText {
    final context = FocusManager.instance.primaryFocus?.context;
    return context?.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  /// Keeps a focus target alive: when the current route's focus scope has no
  /// focused child, focuses its first focusable descendant. Returns true when
  /// focus was seeded.
  static bool ensureFocus() {
    final primary =
        FocusManager.instance.primaryFocus ?? FocusManager.instance.rootScope;
    if (primary is! FocusScopeNode) return false;
    if (primary.focusedChild != null) return false;
    final context = primary.context;
    if (context == null) return false;
    final policy = FocusTraversalGroup.of(context);
    final node = policy.findFirstFocus(primary, ignoreCurrentFocus: true);
    if (node == null || node == primary) return false;
    node.requestFocus();
    return true;
  }

  static bool moveFocus(TraversalDirection direction) {
    ensureFocus();
    final primary = FocusManager.instance.primaryFocus;
    final context = primary?.context;
    if (primary == null || context == null) return false;
    if (Actions.maybeFind<DirectionalFocusIntent>(context) != null) {
      Actions.invoke(context, DirectionalFocusIntent(direction));
      return true;
    }
    return primary.focusInDirection(direction);
  }

  /// Activates the focused control. If nothing was focused yet, seeds focus
  /// (without activating) so the next press confirms the highlighted control.
  static bool confirm() {
    if (ensureFocus()) return true;
    final context =
        FocusManager.instance.primaryFocus?.context ??
        App.rootNavigatorKey.currentContext;
    if (context == null) return false;
    if (Actions.maybeFind<ActivateIntent>(context) != null) {
      Actions.invoke(context, const ActivateIntent());
      return true;
    }
    if (Actions.maybeFind<ButtonActivateIntent>(context) != null) {
      Actions.invoke(context, const ButtonActivateIntent());
      return true;
    }
    return false;
  }

  static bool back() {
    if (App.rootNavigatorKey.currentState?.canPop() ?? false) {
      App.rootNavigatorKey.currentState?.maybePop();
      return true;
    }
    if (App.mainNavigatorKey?.currentState?.canPop() ?? false) {
      App.mainNavigatorKey?.currentState?.maybePop();
      return true;
    }
    return false;
  }
}

/// Translates peripheral/framework key events into app-wide UI focus actions.
class GamepadInput {
  GamepadInput({DateTime Function()? now}) : _now = now ?? DateTime.now;

  final DateTime Function() _now;

  static const directionRepeatGap = Duration(milliseconds: 80);

  DateTime? _lastDirectionRepeat;

  bool get _blocked => InputKeyCapture.active || ReaderInputScope.active;

  bool _allowDirectionRepeat(bool repeat) {
    if (!repeat) {
      _lastDirectionRepeat = _now();
      return true;
    }
    final now = _now();
    final last = _lastDirectionRepeat;
    if (last != null && now.difference(last) < directionRepeatGap) {
      return false;
    }
    _lastDirectionRepeat = now;
    return true;
  }

  /// Handles a key forwarded by the Android `venera/keys` channel.
  bool handleHardwareKey(HardwareKeyEvent event) {
    if (_blocked) return false;
    final key = event.key;
    final action = InputKeyStore.actionFor(key);
    if (action == InputAction.confirm) {
      if (!event.repeat) GamepadFocus.confirm();
      return true;
    }
    if (action == InputAction.back) {
      if (!event.repeat) GamepadFocus.back();
      return true;
    }
    final direction = GamepadFocus.directionForKey(key);
    if (direction != null) {
      if (_allowDirectionRepeat(event.repeat)) {
        GamepadFocus.moveFocus(direction);
      }
      return true;
    }
    // Contextual defaults in app pages (outside the reader), even though the
    // reader's default key map binds A/B to page turns.
    if (key == LogicalKeyboardKey.gameButtonA ||
        key == LogicalKeyboardKey.select) {
      if (!event.repeat) GamepadFocus.confirm();
      return true;
    }
    if (key == LogicalKeyboardKey.gameButtonB) {
      if (!event.repeat) GamepadFocus.back();
      return true;
    }
    return false;
  }

  static final _frameworkActivateKeys = {
    LogicalKeyboardKey.enter,
    LogicalKeyboardKey.numpadEnter,
    LogicalKeyboardKey.space,
    LogicalKeyboardKey.gameButtonA,
    LogicalKeyboardKey.select,
  };

  static final _frameworkBackKeys = {
    LogicalKeyboardKey.escape,
    LogicalKeyboardKey.gameButtonB,
  };

  /// Handles key events arriving through Flutter's keyboard pipeline: mapped
  /// confirm/back keys and gamepad B are claimed; keys Flutter already handles
  /// (arrows, Enter/Space/gameButtonA activation, Esc) only get focus seeded
  /// when needed and are left to the framework, since HardwareKeyboard
  /// handlers cannot suppress the focus dispatch that follows.
  bool handleFrameworkKey(KeyEvent event) {
    if (_blocked) return false;
    if (event is KeyUpEvent) return false;
    if (GamepadFocus.isEditingText) return false;
    final repeat = event is KeyRepeatEvent;
    final key = event.logicalKey;
    final action = InputKeyStore.actionFor(key);
    if (action == InputAction.confirm) {
      if (_frameworkActivateKeys.contains(key)) {
        if (!repeat) GamepadFocus.ensureFocus();
        return false;
      }
      if (!repeat) GamepadFocus.confirm();
      return true;
    }
    if (action == InputAction.back) {
      if (_frameworkBackKeys.contains(key)) return false;
      if (!repeat) GamepadFocus.back();
      return true;
    }
    if (_frameworkActivateKeys.contains(key)) {
      if (!repeat) GamepadFocus.ensureFocus();
      return false;
    }
    if (key == LogicalKeyboardKey.gameButtonB) {
      if (!repeat) GamepadFocus.back();
      return true;
    }
    return false;
  }
}

/// Installs the app-wide gamepad/focus input handling at the MaterialApp root.
class GamepadFocusHost extends StatefulWidget {
  const GamepadFocusHost({super.key, required this.child});

  final Widget child;

  @override
  State<GamepadFocusHost> createState() => _GamepadFocusHostState();
}

class _GamepadFocusHostState extends State<GamepadFocusHost> {
  final _input = GamepadInput();
  HardwareKeySubscription? _hardwareKeys;

  @override
  void initState() {
    super.initState();
    if (App.isAndroid) {
      _hardwareKeys = HardwareKeyService.listen((event) {
        if (_input.handleHardwareKey(event)) {
          _showFocusHighlight();
        }
      });
    }
    HardwareKeyboard.instance.addHandler(_onFrameworkKey);
  }

  bool _onFrameworkKey(KeyEvent event) {
    final handled = _input.handleFrameworkKey(event);
    if (handled) _showFocusHighlight();
    return handled;
  }

  void _showFocusHighlight() {
    if (FocusManager.instance.highlightStrategy !=
        FocusHighlightStrategy.alwaysTraditional) {
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTraditional;
    }
  }

  void _onPointerDown(PointerDownEvent event) {
    if (FocusManager.instance.highlightStrategy !=
        FocusHighlightStrategy.automatic) {
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.automatic;
    }
  }

  @override
  void dispose() {
    _hardwareKeys?.cancel();
    _hardwareKeys = null;
    HardwareKeyboard.instance.removeHandler(_onFrameworkKey);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onPointerDown,
      child: widget.child,
    );
  }
}
