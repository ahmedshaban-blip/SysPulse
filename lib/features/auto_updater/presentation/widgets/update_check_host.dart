import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/app_strings_context.dart';
import '../../data/window_manager_update_presenter.dart';
import '../../data/windows_update_notifier.dart';
import '../../domain/entities/release_info.dart';
import '../../domain/repositories/update_notifier.dart';
import '../../domain/repositories/update_window_presenter.dart';
import '../cubit/update_cubit.dart';
import '../cubit/update_state.dart';
import '../l10n/update_strings.dart';
import 'update_dialog.dart';

/// Starts the launch check and the hourly one, posts the toast, and shows the
/// dialog once, when a release is waiting for an answer.
class UpdateCheckHost extends StatefulWidget {
  const UpdateCheckHost({
    super.key,
    required this.child,
    this.presenter,
    this.notifier,
  });

  final Widget child;

  /// Where the dialog must appear. Left out, the real window is brought
  /// forward, which matters when the app started minimized to the widget.
  final UpdateWindowPresenter? presenter;

  /// The system notification. Left out, a real Windows toast is posted.
  final UpdateNotifier? notifier;

  @override
  State<UpdateCheckHost> createState() => _UpdateCheckHostState();
}

class _UpdateCheckHostState extends State<UpdateCheckHost> {
  /// Guards against a second dialog for the same release.
  String? _shownTag;

  late final UpdateWindowPresenter _presenter =
      widget.presenter ?? const WindowManagerUpdatePresenter();
  late final UpdateNotifier _notifier =
      widget.notifier ?? WindowsUpdateNotifier();

  @override
  void initState() {
    super.initState();
    final UpdateCubit cubit = context.read<UpdateCubit>();
    cubit.startPeriodicChecks();
    unawaited(cubit.checkOnStartup());
  }

  /// The window first, the dialog second: a dialog drawn while the dashboard
  /// is hidden behind the floating widget is a dialog nobody sees.
  Future<void> _revealAndShow(ReleaseInfo release) async {
    try {
      await _presenter.reveal();
    } catch (_) {
      // A window that refuses to come forward must not swallow the offer.
    }
    if (!mounted) return;
    unawaited(showUpdateDialog(context, release));
  }

  Future<void> _announce(ReleaseInfo release) async {
    final UpdateStrings strings = UpdateStrings.of(languageOf(context));
    final String version = release.version?.toString() ?? release.tag;
    try {
      await _notifier.showUpdateReady(
        title: strings.availableTitle,
        body: version,
        onOpen: () => unawaited(_revealAndShow(release)),
      );
    } catch (_) {
      // No toast is a smaller loss than no dialog: the dialog still opens.
    }
  }

  Future<void> _showIfNeeded(BuildContext context, UpdateState state) async {
    final ReleaseInfo? release = state.release;
    if (!state.isDialogVisible || release == null) return;
    if (_shownTag == release.tag) return;
    _shownTag = release.tag;
    unawaited(_announce(release));
    await _revealAndShow(release);
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<UpdateCubit, UpdateState>(
      listenWhen: (UpdateState previous, UpdateState current) =>
          current.isDialogVisible && previous.release != current.release,
      listener: (BuildContext context, UpdateState state) =>
          unawaited(_showIfNeeded(context, state)),
      child: widget.child,
    );
  }
}
