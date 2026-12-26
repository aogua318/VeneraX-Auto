import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:venera/foundation/appdata.dart';
import 'package:venera/fork/auto_scroll.dart';
import 'package:venera/utils/translations.dart';

/// Reader setting: auto scroll speed in milliseconds per screen.
///
/// The slider covers the everyday range (1000–60000 ms) while the field takes
/// any value in the full 100–600000 ms range, always in 100 ms steps.
class ForkAutoScrollMsSetting extends StatefulWidget {
  const ForkAutoScrollMsSetting({
    super.key,
    required this.title,
    this.comicId,
    this.comicSource,
    this.useDeviceSettings = false,
    this.onChanged,
  });

  final String title;
  final String? comicId;
  final String? comicSource;
  final bool useDeviceSettings;
  final VoidCallback? onChanged;

  @override
  State<ForkAutoScrollMsSetting> createState() =>
      _ForkAutoScrollMsSettingState();
}

class _ForkAutoScrollMsSettingState extends State<ForkAutoScrollMsSetting> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  bool _needsSave = false;

  int get _value {
    final raw = widget.comicId != null
        ? appdata.settings.getReaderSetting(
            widget.comicId!,
            widget.comicSource!,
            autoScrollMsPerScreenSetting,
          )
        : widget.useDeviceSettings
        ? appdata.settings.getDeviceReaderSetting(autoScrollMsPerScreenSetting)
        : appdata.settings[autoScrollMsPerScreenSetting];
    return autoScrollMsPerScreenOf(raw);
  }

  void _write(int value, {bool save = false}) {
    if (widget.comicId != null) {
      appdata.settings.setReaderSetting(
        widget.comicId!,
        widget.comicSource!,
        autoScrollMsPerScreenSetting,
        value,
      );
    } else if (widget.useDeviceSettings) {
      appdata.settings.setDeviceReaderSetting(
        autoScrollMsPerScreenSetting,
        value,
      );
    } else {
      appdata.settings[autoScrollMsPerScreenSetting] = value;
    }
    _shownText(value);
    if (save) {
      _save();
    } else {
      _needsSave = true;
    }
    widget.onChanged?.call();
  }

  void _save() {
    if (!_needsSave) return;
    _needsSave = false;
    appdata.saveData();
  }

  void _shownText(int value) {
    final text = '$value';
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  void _commitText(String text) {
    final parsed = int.tryParse(text.trim());
    if (parsed == null) {
      _controller.text = _value.toString();
      return;
    }
    _write(snapAutoScrollMsPerScreen(parsed), save: true);
    if (mounted) setState(() {});
    _controller.text = _value.toString();
  }

  @override
  void initState() {
    super.initState();
    _controller.text = _value.toString();
    _focusNode.addListener(() {
      if (!_focusNode.hasFocus && mounted) {
        _controller.text = _value.toString();
      }
    });
  }

  @override
  void dispose() {
    _save();
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final value = _value;
    final sliderValue = value
        .clamp(autoScrollMsPerScreenSliderMin, autoScrollMsPerScreenSliderMax)
        .toDouble();
    final theme = Theme.of(context);
    return ListTile(
      title: Text(widget.title),
      trailing: Text('$value ms', style: theme.textTheme.bodySmall),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Time to scroll one full screen'.tl,
            style: theme.textTheme.bodySmall,
          ),
          Slider(
            value: sliderValue,
            min: autoScrollMsPerScreenSliderMin.toDouble(),
            max: autoScrollMsPerScreenSliderMax.toDouble(),
            divisions:
                (autoScrollMsPerScreenSliderMax -
                    autoScrollMsPerScreenSliderMin) ~/
                autoScrollMsPerScreenStep,
            onChanged: (value) {
              final snapped = snapAutoScrollMsPerScreen(value);
              setState(() => _write(snapped));
            },
            onChangeEnd: (_) => _save(),
          ),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text('Custom value'.tl, style: theme.textTheme.bodySmall),
              SizedBox(
                width: 108,
                child: TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textAlign: TextAlign.center,
                  decoration: InputDecoration(
                    isDense: true,
                    suffixText: 'ms',
                    hintText: '100-600000',
                    border: const OutlineInputBorder(),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                  ),
                  onSubmitted: _commitText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
