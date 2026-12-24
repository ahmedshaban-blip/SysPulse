import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/l10n/app_strings_context.dart';
import '../l10n/service_strings.dart';
import '../cubit/services_manager_state.dart';
import '../../../../core/widgets/count_filter_chip.dart';

/// Search field plus the filter chips. Ctrl+K focuses the field; the shortcut
/// itself is wired by the page.
class ServicesToolbar extends StatefulWidget {
  const ServicesToolbar({
    required this.state,
    required this.searchFocusNode,
    required this.onQueryChanged,
    required this.onFilterChanged,
    super.key,
  });

  final ServicesManagerState state;
  final FocusNode searchFocusNode;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<ServicesFilter> onFilterChanged;

  @override
  State<ServicesToolbar> createState() => _ServicesToolbarState();
}

class _ServicesToolbarState extends State<ServicesToolbar> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.state.searchQuery);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ServiceStrings strings = ServiceStrings.of(languageOf(context));
    final QuvloxTokens tokens = context.quvlox;
    final ServicesManagerState state = widget.state;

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
          count: state.services.length,
          selected: state.filter == ServicesFilter.all,
          onTap: () => widget.onFilterChanged(ServicesFilter.all),
        ),
        const SizedBox(width: 6),
        CountFilterChip(
          label: strings.filterRunning,
          count: state.runningCount,
          selected: state.filter == ServicesFilter.running,
          onTap: () => widget.onFilterChanged(ServicesFilter.running),
        ),
        const SizedBox(width: 6),
        CountFilterChip(
          label: strings.filterAutomatic,
          count: state.automaticCount,
          selected: state.filter == ServicesFilter.automatic,
          onTap: () => widget.onFilterChanged(ServicesFilter.automatic),
        ),
        const SizedBox(width: 6),
        CountFilterChip(
          label: strings.filterThirdParty,
          count: state.thirdPartyCount,
          selected: state.filter == ServicesFilter.thirdParty,
          onTap: () => widget.onFilterChanged(ServicesFilter.thirdParty),
        ),
      ],
    );
  }
}
