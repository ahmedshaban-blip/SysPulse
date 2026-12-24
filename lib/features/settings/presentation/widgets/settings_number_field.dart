import 'package:flutter/material.dart';

import '../../../../core/theme/quvlox_tokens.dart';

/// A labelled number box. The value on screen always comes from the state, so a
/// clamped number shows as clamped instead of as what was typed.
class SettingsNumberField extends StatefulWidget {
  const SettingsNumberField({
    super.key,
    required this.label,
    required this.value,
    required this.suffix,
    required this.onSubmitted,
  });

  final String label;
  final int value;
  final String suffix;
  final ValueChanged<int> onSubmitted;

  @override
  State<SettingsNumberField> createState() => _SettingsNumberFieldState();
}

class _SettingsNumberFieldState extends State<SettingsNumberField> {
  late final TextEditingController _controller =
      TextEditingController(text: '${widget.value}');
  final FocusNode _focus = FocusNode();

  @override
  void didUpdateWidget(SettingsNumberField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value && !_focus.hasFocus) {
      _controller.text = '${widget.value}';
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _submit(String raw) {
    final int? parsed = int.tryParse(raw.trim());
    _focus.unfocus();
    if (parsed == null) {
      _controller.text = '${widget.value}';
      return;
    }
    widget.onSubmitted(parsed);
  }

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              widget.label,
              style: TextStyle(fontSize: 13, color: tokens.textPrimary),
            ),
          ),
          SizedBox(
            width: 92,
            child: TextField(
              controller: _controller,
              focusNode: _focus,
              textAlign: TextAlign.end,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              onSubmitted: _submit,
              style: TextStyle(fontSize: 13, color: tokens.textPrimary),
              decoration: const InputDecoration(
                isDense: true,
                border: OutlineInputBorder(),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            widget.suffix,
            style: TextStyle(fontSize: 12, color: tokens.textSecondary),
          ),
        ],
      ),
    );
  }
}
