import 'dart:convert';
import 'dart:io';

import 'package:equatable/equatable.dart';

enum PowerPlanCategory { quiet, balanced, highPerformance, custom }

class WindowsPowerPlan extends Equatable {
  const WindowsPowerPlan({
    required this.guid,
    required this.name,
    required this.isActive,
    required this.category,
  });

  final String guid;
  final String name;
  final bool isActive;
  final PowerPlanCategory category;

  @override
  List<Object?> get props => <Object?>[guid, name, isActive, category];
}

/// Manages Windows Power Schemes via `powercfg` for instant switching between
/// Quiet / Power Saver (cooler temps & lower fan noise), Balanced, and High /
/// Ultimate Performance modes.
class Win32PowerPlanService {
  static const String powerSaverGuid = 'a1841308-3541-4fab-bc81-f71556f20b4a';
  static const String balancedGuid = '381b4222-f694-41f0-9685-ff5bb260df2e';
  static const String highPerformanceGuid =
      '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c';
  static const String ultimatePerformanceGuid =
      'e9a42b02-d5df-448d-aa00-03f14749eb61';

  static final RegExp _schemeRegex = RegExp(
    r'([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})\s*\(([^)]+)\)(\s*\*)?',
  );

  Future<List<WindowsPowerPlan>> listPowerPlans() async {
    if (!Platform.isWindows) return <WindowsPowerPlan>[];

    try {
      final result = await Process.run(
        'powercfg',
        const <String>['/list'],
        runInShell: false,
      );
      if (result.exitCode != 0) return <WindowsPowerPlan>[];

      final lines = const LineSplitter().convert(result.stdout.toString());
      final plans = <WindowsPowerPlan>[];

      for (final line in lines) {
        final match = _schemeRegex.firstMatch(line);
        if (match == null) continue;
        final guid = match.group(1)!.toLowerCase();
        final name = match.group(2)!.trim();
        final isActive = (match.group(3) ?? '').contains('*');

        plans.add(
          WindowsPowerPlan(
            guid: guid,
            name: name,
            isActive: isActive,
            category: _classifyPlan(guid, name),
          ),
        );
      }

      return plans;
    } catch (_) {
      return <WindowsPowerPlan>[];
    }
  }

  Future<bool> setActivePowerPlan(String guid) async {
    if (!Platform.isWindows || guid.isEmpty) return false;
    try {
      final res = await Process.run(
        'powercfg',
        <String>['/setactive', guid],
        runInShell: false,
      );
      return res.exitCode == 0;
    } catch (_) {
      return false;
    }
  }

  /// Duplicates the built-in Windows Power Saver or High Performance scheme
  /// if OEM Modern Standby hid it, then activates it.
  Future<bool> ensureAndActivatePreset(PowerPlanCategory preset) async {
    final plans = await listPowerPlans();
    final existing = plans.where((p) => p.category == preset).toList();
    if (existing.isNotEmpty) {
      return setActivePowerPlan(existing.first.guid);
    }

    final targetGuid = switch (preset) {
      PowerPlanCategory.quiet => powerSaverGuid,
      PowerPlanCategory.balanced => balancedGuid,
      PowerPlanCategory.highPerformance => highPerformanceGuid,
      PowerPlanCategory.custom => balancedGuid,
    };

    if (await setActivePowerPlan(targetGuid)) {
      return true;
    }

    // Attempt to restore hidden scheme via duplicatescheme
    try {
      await Process.run(
        'powercfg',
        <String>['/duplicatescheme', targetGuid],
        runInShell: false,
      );
      final refreshed = await listPowerPlans();
      final match = refreshed.where((p) => p.category == preset).toList();
      if (match.isNotEmpty) {
        return await setActivePowerPlan(match.first.guid);
      }
    } catch (_) {}

    return false;
  }

  PowerPlanCategory _classifyPlan(String guid, String name) {
    final lower = name.toLowerCase();
    if (guid == powerSaverGuid ||
        lower.contains('saver') ||
        lower.contains('quiet') ||
        lower.contains('eco') ||
        lower.contains('battery')) {
      return PowerPlanCategory.quiet;
    }
    if (guid == highPerformanceGuid ||
        guid == ultimatePerformanceGuid ||
        lower.contains('high') ||
        lower.contains('ultimate') ||
        lower.contains('turbo') ||
        lower.contains('performance')) {
      return PowerPlanCategory.highPerformance;
    }
    if (guid == balancedGuid || lower.contains('balanced')) {
      return PowerPlanCategory.balanced;
    }
    return PowerPlanCategory.custom;
  }
}
