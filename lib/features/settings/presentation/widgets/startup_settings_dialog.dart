import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/l10n/app_strings_context.dart';
import '../../../../core/l10n/l10n_fill.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../l10n/settings_strings.dart';
import '../../../../core/windows/startup_registration_service.dart';

/// Settings surface for SysPulse's own start-with-Windows entry.
///
/// The switch shows the real registry entry: it is read when the dialog opens
/// and re-read after every change, so it never shows a wish instead of a fact.
class StartupSettingsDialog extends StatefulWidget {
  const StartupSettingsDialog({super.key, this.service});

  final StartupRegistrationService? service;

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (_) => const StartupSettingsDialog(),
    );
  }

  @override
  State<StartupSettingsDialog> createState() => _StartupSettingsDialogState();
}

class _StartupSettingsDialogState extends State<StartupSettingsDialog> {
  late final StartupRegistrationService _service =
      widget.service ?? StartupRegistrationService();

  bool _isEnabled = false;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _registeredCommand;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final command = await _service.registeredCommand();
    if (!mounted) return;
    setState(() {
      _registeredCommand = command;
      _isEnabled = command != null;
      _isLoading = false;
    });
  }

  Future<void> _setEnabled(bool enabled) async {
    setState(() {
      _isSaving = true;
      _error = null;
    });
    final ok = await _service.setEnabled(enabled);
    final command = await _service.registeredCommand();
    if (!mounted) return;
    setState(() {
      _isSaving = false;
      _registeredCommand = command;
      _isEnabled = command != null;
      _error = ok && (_isEnabled == enabled)
          ? null
          : SettingsStrings.of(languageOf(context)).startupRejected;
    });
  }

  @override
  Widget build(BuildContext context) {
    final SettingsStrings strings = SettingsStrings.of(languageOf(context));
    final tokens = context.quvlox;

    return Dialog(
      backgroundColor: tokens.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: tokens.borderSubtle),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(Icons.tune_rounded, size: 18, color: tokens.primary),
                  const SizedBox(width: 8),
                  Text(
                    strings.startupDialogTitle,
                    style: AppTheme.display(context, fontSize: 16),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: strings.close,
                    iconSize: 18,
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon:
                        Icon(Icons.close_rounded, color: tokens.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Material(
                color: tokens.surfaceSubtle,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(color: tokens.borderSubtle),
                ),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _isEnabled,
                    onChanged: (_isLoading || _isSaving) ? null : _setEnabled,
                    title: Text(
                      strings.startWithWindowsLabel,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary,
                      ),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        strings.startWithWindowsNote,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
                    secondary: Icon(
                      Icons.power_settings_new_rounded,
                      size: 18,
                      color: tokens.primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (_isLoading)
                Text(
                  strings.readingStartup,
                  style: AppTheme.mono(
                    context,
                    fontSize: 10.5,
                    color: tokens.textSecondary,
                  ),
                )
              else
                Text(
                  _isEnabled
                      ? fillTemplate(strings.startupEntry,
                          <String, String>{'command': _registeredCommand ?? ''})
                      : strings.noStartupEntry,
                  style: AppTheme.mono(
                    context,
                    fontSize: 10.5,
                    color: tokens.textSecondary,
                  ),
                ),
              if (_error != null) ...<Widget>[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: AppTheme.mono(
                    context,
                    fontSize: 10.5,
                    color: tokens.error,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
