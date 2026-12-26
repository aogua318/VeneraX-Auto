import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:venera/components/components.dart';
import 'package:venera/foundation/app.dart';
import 'package:venera/foundation/appdata.dart';
import 'package:venera/foundation/shortcuts.dart';
import 'package:venera/fork/hardware_keys.dart';
import 'package:venera/fork/input_key_map.dart';
import 'package:venera/utils/translations.dart';

/// Android-only settings page mapping gamepad, DPAD, keyboard and media keys
/// to reader actions.
class PeripheralKeyMapSettings extends StatefulWidget {
  const PeripheralKeyMapSettings({super.key});

  @override
  State<PeripheralKeyMapSettings> createState() =>
      _PeripheralKeyMapSettingsState();
}

class _PeripheralKeyMapSettingsState extends State<PeripheralKeyMapSettings> {
  final _jumpController = TextEditingController();
  final _jumpFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _jumpController.text =
        '${inputJumpPageCountOf(appdata.settings[inputJumpPageCountSetting])}';
    _jumpFocusNode.addListener(() {
      if (!_jumpFocusNode.hasFocus) {
        _commitJumpCount(_jumpController.text);
      }
    });
  }

  @override
  void dispose() {
    _jumpFocusNode.dispose();
    _jumpController.dispose();
    super.dispose();
  }

  void _commitJumpCount(String text, {bool save = true}) {
    final parsed = int.tryParse(text.trim());
    if (parsed == null) {
      _jumpController.text =
          '${inputJumpPageCountOf(appdata.settings[inputJumpPageCountSetting])}';
      return;
    }
    final value = inputJumpPageCountOf(parsed);
    if (appdata.settings[inputJumpPageCountSetting] != value) {
      appdata.settings[inputJumpPageCountSetting] = value;
      if (save) appdata.saveData();
    }
    _jumpController.text = '$value';
    if (mounted) setState(() {});
  }

  Future<void> _capture(InputAction action) async {
    final keySpec = await showDialog<String>(
      context: context,
      builder: (_) => _KeyCaptureDialog(action: action),
    );
    if (keySpec == null || !mounted) return;
    await InputKeyStore.bind(keySpec, action);
    if (mounted) setState(() {});
  }

  Future<void> _remove(String keySpec) async {
    await InputKeyStore.unbind(keySpec);
    if (mounted) setState(() {});
  }

  Future<void> _resetDefaults() async {
    await InputKeyStore.resetDefaults();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final bindings = InputKeyStore.currentBindings();
    return Scaffold(
      appBar: Appbar(
        title: Text('Peripheral key mapping'.tl),
        actions: [
          Tooltip(
            message: 'Restore defaults'.tl,
            child: IconButton(
              icon: const Icon(Icons.restart_alt),
              onPressed: _resetDefaults,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tap an action, then press a key or gamepad button. Tap a key tag to remove it.'
                      .tl,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 4),
                Text(
                  'In app pages (outside the reader): DPAD moves focus, A confirms, B goes back.'
                      .tl,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          ListTile(
            title: Text('Pages per jump'.tl),
            subtitle: Text('$inputJumpPageCountMin-$inputJumpPageCountMax'),
            trailing: SizedBox(
              width: 96,
              child: TextField(
                key: const ValueKey('jump-page-count-field'),
                controller: _jumpController,
                focusNode: _jumpFocusNode,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                textAlign: TextAlign.center,
                decoration: const InputDecoration(
                  isDense: true,
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                ),
                onSubmitted: (text) {
                  _commitJumpCount(text);
                  _jumpFocusNode.unfocus();
                },
              ),
            ),
          ),
          for (final action in InputAction.values)
            _buildActionTile(action, [
              for (final entry in bindings.entries)
                if (entry.value == action) entry.key,
            ]),
        ],
      ),
    );
  }

  Widget _buildActionTile(InputAction action, List<String> keys) {
    final colors = Theme.of(context).colorScheme;
    return ListTile(
      title: Text(action.title.tl),
      subtitle: keys.isEmpty
          ? Text('Not set'.tl, style: TextStyle(color: colors.outline))
          : Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final key in keys)
                    _KeyTag(
                      label: inputKeyLabel(key),
                      onTap: () => _remove(key),
                    ),
                ],
              ),
            ),
      trailing: Icon(Icons.add, color: colors.primary),
      onTap: () => _capture(action),
    );
  }
}

class _KeyTag extends StatelessWidget {
  const _KeyTag({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label, style: const TextStyle(fontSize: 13)),
              const SizedBox(width: 4),
              Icon(Icons.close, size: 14, color: colors.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

class _KeyCaptureDialog extends StatefulWidget {
  const _KeyCaptureDialog({required this.action});

  final InputAction action;

  @override
  State<_KeyCaptureDialog> createState() => _KeyCaptureDialogState();
}

class _KeyCaptureDialogState extends State<_KeyCaptureDialog> {
  final _focusNode = FocusNode();
  HardwareKeySubscription? _hardwareSub;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    InputKeyCapture.active = true;
    if (App.isAndroid) {
      _hardwareSub = HardwareKeyService.listen(_onHardwareKey);
    }
  }

  @override
  void dispose() {
    _hardwareSub?.cancel();
    InputKeyCapture.active = false;
    _focusNode.dispose();
    super.dispose();
  }

  void _finish(String keySpec) {
    if (_done) return;
    _done = true;
    InputKeyCapture.suppressRepeats(keySpec);
    if (mounted) context.pop(keySpec);
  }

  void _onHardwareKey(HardwareKeyEvent event) {
    if (event.repeat) return;
    _finish(inputKeySpec(event.key));
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      return KeyEventResult.ignored;
    }
    if (event is KeyDownEvent &&
        !KeyBinding.modifierKeys.contains(event.logicalKey)) {
      _finish(inputKeySpec(event.logicalKey));
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    return ContentDialog(
      title: widget.action.title.tl,
      content: Focus(
        focusNode: _focusNode,
        autofocus: true,
        onKeyEvent: _onKey,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _focusNode.requestFocus,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Press a key or gamepad button'.tl,
                style: const TextStyle(fontSize: 14),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => context.pop(), child: Text('Cancel'.tl)),
      ],
    );
  }
}
