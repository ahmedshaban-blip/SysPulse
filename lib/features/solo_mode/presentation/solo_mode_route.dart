import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/injection_container.dart';
import 'cubit/solo_mode_cubit.dart';
import 'pages/solo_mode_page.dart';

/// Opens Solo Mode with the app-wide cubit, so the selection the user made
/// last time is the one they see.
Route<void> soloModeRoute() {
  return MaterialPageRoute<void>(
    builder: (BuildContext context) => BlocProvider<SoloModeCubit>.value(
      value: sl<SoloModeCubit>()..load(),
      child: const SoloModePage(),
    ),
  );
}
