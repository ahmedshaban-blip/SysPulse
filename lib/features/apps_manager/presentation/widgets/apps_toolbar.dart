import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/l10n/app_strings_context.dart';
import '../l10n/apps_strings.dart';
import '../../../../core/widgets/count_filter_chip.dart';
import '../cubit/apps_manager_state.dart';

/// Search field and filter chips for the Apps table.
class AppsToolbar extends StatefulWidget {
  const AppsToolbar({
    required this.state,
    required this.searchFocusNode,
    required this.onQueryChanged,
    required this.onFilterChanged,
    super.key,
  });

  final AppsManagerState state;
  final FocusNode searchFocusNode;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<AppsFilter> onFilterChanged;

  @override
  State<AppsToolbar> createState() => _AppsToolbarState();
}

class _AppsToolbarState extends State<AppsToolbar> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.state.searchQuery);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppsStrings strings = AppsStrings.of(languageOf(context));
    final QuvloxTokens tokens = context.quvlox;
    final AppsManagerState state = widget.state;

    return Row(
      children: <Widget>[
        SizedBox(
          width: 330,
          height: 36,
          child: TextField(
            controller: _controller,
            focusNode: widget.searchFocusNode,
            onChanged: widget.onQueryChanged,
            style: const TextStyle(fontSize: 12.5),
            decoration: InputDecoration(
              hintText: strings.searchHint,
              prefixIcon: const Icon(Icons.search_rounded, size: 17),
              suffixIcon: state.searchQuery.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Center(
                        widthFactor: 1,
                        child: Text(
                          strings.shortcutHint,
                          style: AppTheme.mono(
                            context,
                            fontSize: 9,
                            color: tokens.textSecondary,
                          ),
                        ),
                      ),
                    )
                  : IconButton(
                      icon: const Icon(Icons.close_rounded, size: 15),
                      onPressed: () {
                        _controller.clear();
                        widget.onQueryChanged('');
                      },
                    ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        CountFilterChip(
          label: strings.filterAll,
          count: state.apps.length,
          selected: state.filter == AppsFilter.all,
          onTap: () => widget.onFilterChanged(AppsFilter.all),
        ),
        const SizedBox(width: 6),
        CountFilterChip(
          label: strings.filterApplications,
          count: state.applicationCount,
          selected: state.filter == AppsFilter.applications,
          onTap: () => widget.onFilterChanged(AppsFilter.applications),
        ),
        const SizedBox(width: 6),
        CountFilterChip(
          label: strings.filterSystem,
          count: state.systemCount,
          selected: state.filter == AppsFilter.system,
          onTap: () => widget.onFilterChanged(AppsFilter.system),
        ),
        const SizedBox(width: 6),
        CountFilterChip(
          label: strings.filterStore,
          count: state.storeCount,
          selected: state.filter == AppsFilter.store,
          onTap: () => widget.onFilterChanged(AppsFilter.store),
        ),
      ],
    );
  }
}
