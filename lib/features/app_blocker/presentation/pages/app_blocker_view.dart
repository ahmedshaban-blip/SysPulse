import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/l10n/app_strings_context.dart';
import '../../../../core/l10n/l10n_fill.dart';
import '../l10n/blocker_strings.dart';
import '../cubit/blocker_cubit.dart';
import '../cubit/blocker_state.dart';

class AppBlockerView extends StatefulWidget {
  const AppBlockerView({super.key});

  @override
  State<AppBlockerView> createState() => _AppBlockerViewState();
}

class _AppBlockerViewState extends State<AppBlockerView> {
  final TextEditingController _exeController = TextEditingController();
  bool _applyIfeoOnAdd = false;

  @override
  void dispose() {
    _exeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final BlockerStrings strings = BlockerStrings.of(languageOf(context));
    final tokens = context.quvlox;

    return BlocBuilder<BlockerCubit, BlockerState>(
      builder: (context, state) {
        return Row(
          children: <Widget>[
            // Left Column: Freeze / Blacklist Engine + Watchdog Log
            Expanded(
              flex: 5,
              child: Container(
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: tokens.borderSubtle, width: 1),
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Text(
                          strings.engineTitle,
                          style: AppTheme.display(context, fontSize: 16),
                        ),
                        const Spacer(),
                        Text(
                          strings.watchdogTitle,
                          style: TextStyle(
                            fontSize: 12,
                            color: tokens.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Switch(
                          value: state.isWatchdogEnabled,
                          activeThumbColor: tokens.primary,
                          onChanged: (val) =>
                              context.read<BlockerCubit>().toggleWatchdog(val),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: TextField(
                            controller: _exeController,
                            decoration: InputDecoration(
                              hintText: strings.exeHint,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilterChip(
                          label: Text(strings.ifeoLock),
                          selected: _applyIfeoOnAdd,
                          onSelected: (val) =>
                              setState(() => _applyIfeoOnAdd = val),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.icon(
                          onPressed: () {
                            final text = _exeController.text.trim();
                            if (text.isEmpty) return;
                            context.read<BlockerCubit>().addBlockedExecutable(
                                  text,
                                  enableIfeo: _applyIfeoOnAdd,
                                );
                            _exeController.clear();
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: tokens.accent,
                            foregroundColor: tokens.onAccent,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          icon: const Icon(Icons.lock_outline, size: 16),
                          label: Text(
                            strings.freezeApp,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    if (state.statusMessage != null ||
                        state.errorMessage != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: state.errorMessage != null
                                ? tokens.errorSubtle
                                : tokens.successSubtle,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: state.errorMessage != null
                                  ? tokens.error
                                  : tokens.success,
                              width: 1,
                            ),
                          ),
                          child: Text(
                            state.errorMessage ?? state.statusMessage!,
                            style: TextStyle(
                              fontSize: 12,
                              color: state.errorMessage != null
                                  ? tokens.error
                                  : tokens.success,
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    Text(
                      fillTemplate(strings.frozenTitle,
                          <String, String>{'n': '${state.rules.length}'}),
                      style: AppTheme.mono(
                        context,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: tokens.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      flex: 3,
                      child: state.rules.isEmpty
                          ? Center(
                              child: Text(
                                strings.frozenEmpty,
                                style: TextStyle(
                                  color: tokens.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            )
                          : ListView.separated(
                              itemCount: state.rules.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 6),
                              itemBuilder: (context, index) {
                                final rule = state.rules[index];
                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: tokens.surfaceSubtle,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: tokens.borderSubtle,
                                      width: 1,
                                    ),
                                  ),
                                  child: Row(
                                    children: <Widget>[
                                      Icon(
                                        Icons.gpp_bad_outlined,
                                        size: 16,
                                        color: tokens.accent,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: <Widget>[
                                            Text(
                                              rule.executableName,
                                              style: AppTheme.mono(
                                                context,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            Text(
                                              '${fillTemplate(strings.blockedCount, <String, String>{
                                                    'n': '${rule.blockedCount}'
                                                  })}'
                                              ' • ${rule.ifeoLocked ? strings.ifeoLocked : strings.watchdogActive}',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: tokens.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Tooltip(
                                        message: strings.toggleIfeo,
                                        child: Switch(
                                          value: rule.ifeoLocked,
                                          activeThumbColor: tokens.accent,
                                          onChanged: (val) => context
                                              .read<BlockerCubit>()
                                              .toggleIfeoLock(
                                                rule.executableName,
                                                val,
                                              ),
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: strings.unblockApp,
                                        onPressed: () => context
                                            .read<BlockerCubit>()
                                            .removeBlockedExecutable(
                                              rule.executableName,
                                            ),
                                        icon: Icon(
                                          Icons.lock_open_rounded,
                                          size: 18,
                                          color: tokens.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      fillTemplate(strings.logsTitle,
                          <String, String>{'n': '${state.logs.length}'}),
                      style: AppTheme.mono(
                        context,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: tokens.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      flex: 2,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: tokens.surfaceSubtle,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: tokens.borderSubtle,
                            width: 1,
                          ),
                        ),
                        child: state.logs.isEmpty
                            ? Text(
                                strings.logsEmpty,
                                style: AppTheme.mono(
                                  context,
                                  fontSize: 11,
                                  color: tokens.textSecondary,
                                ),
                              )
                            : ListView.builder(
                                itemCount: state.logs.length,
                                itemBuilder: (context, i) {
                                  final log = state.logs[i];
                                  final ts =
                                      '${log.timestamp.hour.toString().padLeft(2, '0')}:${log.timestamp.minute.toString().padLeft(2, '0')}:${log.timestamp.second.toString().padLeft(2, '0')}';
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Text(
                                      fillTemplate(
                                          strings.logLine, <String, String>{
                                        'time': ts,
                                        'app': log.executableName,
                                        'mechanism': log.mechanism,
                                      }),
                                      style: AppTheme.mono(
                                        context,
                                        fontSize: 11,
                                        color: tokens.accent,
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 16),
            // Right Column: Startup & Scheduled Task Guard
            Expanded(
              flex: 4,
              child: Container(
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: tokens.borderSubtle, width: 1),
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Text(
                          strings.startupTitle,
                          style: AppTheme.display(context, fontSize: 16),
                        ),
                        const Spacer(),
                        IconButton(
                          tooltip: strings.refreshStartup,
                          onPressed: () => context
                              .read<BlockerCubit>()
                              .refreshStartupItems(),
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                        ),
                      ],
                    ),
                    Text(
                      strings.startupGuardNote,
                      style: TextStyle(
                        fontSize: 12,
                        color: tokens.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: state.isLoading
                          ? Center(
                              child: CircularProgressIndicator(
                                color: tokens.primary,
                              ),
                            )
                          : ListView.separated(
                              itemCount: state.startupItems.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 6),
                              itemBuilder: (context, idx) {
                                final item = state.startupItems[idx];
                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: tokens.surfaceSubtle,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: tokens.borderSubtle,
                                      width: 1,
                                    ),
                                  ),
                                  child: Row(
                                    children: <Widget>[
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: <Widget>[
                                            Row(
                                              children: <Widget>[
                                                Flexible(
                                                  child: Text(
                                                    item.name,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 6),
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 5,
                                                    vertical: 1,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: tokens.infoSubtle,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      4,
                                                    ),
                                                  ),
                                                  child: Text(
                                                    item.sourceType,
                                                    style: AppTheme.mono(
                                                      context,
                                                      fontSize: 9,
                                                      color: tokens.info,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            Text(
                                              item.commandOrPath,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTheme.mono(
                                                context,
                                                fontSize: 10,
                                                color: tokens.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Switch(
                                        value: item.isEnabled,
                                        activeThumbColor: tokens.primary,
                                        onChanged: (val) => context
                                            .read<BlockerCubit>()
                                            .toggleStartupGuardItem(item, val),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
