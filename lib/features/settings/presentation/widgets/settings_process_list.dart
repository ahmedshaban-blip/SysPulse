import 'package:flutter/material.dart';

import '../../../../core/theme/quvlox_tokens.dart';

/// A named list the user edits by hand: process names go in, chips come out.
class SettingsProcessList extends StatefulWidget {
  const SettingsProcessList({
    super.key,
    required this.label,
    required this.hint,
    required this.addLabel,
    required this.removeLabel,
    required this.emptyLabel,
    required this.entries,
    required this.onAdd,
    required this.onRemove,
  });

  final String label;
  final String hint;
  final String addLabel;
  final String removeLabel;
  final String emptyLabel;
  final List<String> entries;
  final ValueChanged<String> onAdd;
  final ValueChanged<String> onRemove;

  @override
  State<SettingsProcessList> createState() => _SettingsProcessListState();
}

class _SettingsProcessListState extends State<SettingsProcessList> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _add() {
    final String raw = _controller.text.trim();
    if (raw.isEmpty) return;
    widget.onAdd(raw);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            widget.label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: _controller,
                  onSubmitted: (_) => _add(),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: widget.hint,
                    border: const OutlineInputBorder(),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(onPressed: _add, child: Text(widget.addLabel)),
            ],
          ),
          const SizedBox(height: 8),
          if (widget.entries.isEmpty)
            Text(
              widget.emptyLabel,
              style: TextStyle(fontSize: 12, color: tokens.textSecondary),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final String entry in widget.entries)
                  InputChip(
                    label: Text(entry),
                    onDeleted: () => widget.onRemove(entry),
                    deleteButtonTooltipMessage: widget.removeLabel,
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
