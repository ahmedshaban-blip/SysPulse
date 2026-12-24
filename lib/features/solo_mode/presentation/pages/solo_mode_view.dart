import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection_container.dart';
import '../cubit/solo_mode_cubit.dart';
import 'solo_mode_page.dart';

/// The dashboard tab: reads the saved selection once, then hands the page the
/// app-wide cubit so the badge and the page always agree.
class SoloModeView extends StatefulWidget {
  const SoloModeView({super.key});

  @override
  State<SoloModeView> createState() => _SoloModeViewState();
}

class _SoloModeViewState extends State<SoloModeView> {
  late final SoloModeCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = sl<SoloModeCubit>();
    _cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SoloModeCubit>.value(
      value: _cubit,
      child: const SoloModePage(),
    );
  }
}
