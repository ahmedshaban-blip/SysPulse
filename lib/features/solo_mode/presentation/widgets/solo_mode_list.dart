import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/quvlox_tokens.dart';
import '../../domain/entities/solo_group.dart';
import '../l10n/solo_mode_strings.dart';
import 'solo_group_row.dart';
import 'solo_search_field.dart';

/// The app list with a search box over it: typing filters, the arrow keys walk
/// the results and Enter picks the row they are standing on.
class SoloModeList extends StatefulWidget {
  const SoloModeList({
    super.key,
    required this.groups,
    required this.strings,
    required this.onToggle,
  });

  final List<SoloGroup> groups;
  final SoloModeStrings strings;
  final ValueChanged<String> onToggle;

  @override
  State<SoloModeList> createState() => _SoloModeListState();
}

class _SoloModeListState extends State<SoloModeList> {
  final TextEditingController _search = TextEditingController();
  int _highlighted = 0;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Case-insensitive, on the executable name, which is what the rows show.
  List<SoloGroup> get _visible {
    final String query = _search.text.trim().toLowerCase();
    if (query.isEmpty) return widget.groups;
    return widget.groups
        .where((SoloGroup g) => g.executableName.toLowerCase().contains(query))
        .toList();
  }

  void _typed(String _) => setState(() => _highlighted = 0);

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final List<SoloGroup> visible = _visible;
    final LogicalKeyboardKey key = event.logicalKey;

    if (key == LogicalKeyboardKey.arrowDown) {
      if (visible.isEmpty) return KeyEventResult.handled;
      setState(() {
        _highlighted = (_highlighted + 1).clamp(0, visible.length - 1);
      });
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      if (visible.isEmpty) return KeyEventResult.handled;
      setState(() {
        _highlighted = (_highlighted - 1).clamp(0, visible.length - 1);
      });
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      if (visible.isEmpty) return KeyEventResult.handled;
      final SoloGroup row = visible[_highlighted.clamp(0, visible.length - 1)];
      if (!row.isProtected) widget.onToggle(row.executableName);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    final List<SoloGroup> visible = _visible;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Focus(
          onKeyEvent: _onKey,
          child: SoloSearchField(
            controller: _search,
            strings: widget.strings,
            onChanged: _typed,
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: visible.isEmpty
              ? Center(
                  child: Text(
                    widget.strings.noMatches,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontStyle: FontStyle.italic,
                      color: tokens.textSecondary,
                    ),
                  ),
                )
              : ListView.builder(
                  itemCount: visible.length,
                  itemBuilder: (BuildContext context, int index) {
                    final SoloGroup group = visible[index];
                    return SoloGroupRow(
                      group: group,
                      isHighlighted: index == _highlighted,
                      onTap: () => widget.onToggle(group.executableName),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
