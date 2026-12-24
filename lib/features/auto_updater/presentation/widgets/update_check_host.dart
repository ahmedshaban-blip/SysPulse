import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/release_info.dart';
import '../cubit/update_cubit.dart';
import '../cubit/update_state.dart';
import 'update_dialog.dart';

/// Starts the startup check and shows the dialog once, when a release is
/// waiting for an answer. It never blocks the window it wraps.
class UpdateCheckHost extends StatefulWidget {
  const UpdateCheckHost({super.key, required this.child});

  final Widget child;

  @override
  State<UpdateCheckHost> createState() => _UpdateCheckHostState();
}

class _UpdateCheckHostState extends State<UpdateCheckHost> {
  /// Guards against a second dialog for the same release.
  String? _shownTag;

  @override
  void initState() {
    super.initState();
    unawaited(context.read<UpdateCubit>().checkOnStartup());
  }

  void _showIfNeeded(BuildContext context, UpdateState state) {
    final ReleaseInfo? release = state.release;
    if (!state.isDialogVisible || release == null) return;
    if (_shownTag == release.tag) return;
    _shownTag = release.tag;
    unawaited(showUpdateDialog(context, release));
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<UpdateCubit, UpdateState>(
      listenWhen: (UpdateState previous, UpdateState current) =>
          current.isDialogVisible && previous.release != current.release,
      listener: _showIfNeeded,
      child: widget.child,
    );
  }
}
