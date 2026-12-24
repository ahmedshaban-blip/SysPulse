import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection_container.dart';
import '../cubit/windows_update_cubit.dart';
import 'windows_update_page.dart';

/// The dashboard tab: reads the saved record once, then hands the page the
/// app-wide cubit.
class WindowsUpdateView extends StatefulWidget {
  const WindowsUpdateView({super.key});

  @override
  State<WindowsUpdateView> createState() => _WindowsUpdateViewState();
}

class _WindowsUpdateViewState extends State<WindowsUpdateView> {
  late final WindowsUpdateCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = sl<WindowsUpdateCubit>();
    _cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<WindowsUpdateCubit>.value(
      value: _cubit,
      child: const WindowsUpdatePage(),
    );
  }
}
