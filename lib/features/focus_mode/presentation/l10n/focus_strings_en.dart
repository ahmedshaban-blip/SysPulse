import 'focus_strings.dart';

const FocusStrings englishFocusStrings = FocusStrings(
  activeTitle: "FOCUS & GAMING MODE ACTIVE",
  standbyTitle: "Focus & Gaming Mode Standby",
  activeSubtitle:
      "{n} app(s) frozen • Click Deactivate to restore all apps & Power Plan.",
  standbySubtitle:
      "One click freezes heavy apps, purges RAM, and switches Windows Power Plan.",
  applying: "Applying...",
  deactivate: "Deactivate & Restore",
  activate: "Activate Focus Mode",
  pipelineTitle: "AUTOMATION PIPELINE CONTROLS",
  freezeMethodTitle: "Freeze Method: True Suspend (0.0% CPU)",
  freezeMethodSuspend:
      "Uses NtSuspendProcess (freezes apps to 0% CPU, restores tabs cleanly on exit).",
  freezeMethodEco:
      "Uses Windows 11 EcoQoS Efficiency Mode (keeps apps alive at lowest priority).",
  purgeTitle: "Purge Standby RAM on Activation",
  purgeSubtitle:
      "Runs psapi.dll EmptyWorkingSet immediately when Focus Mode starts.",
  planTitle: "Switch Power Plan & Restore Automatically",
  planSubtitle:
      "Activates selected Windows Power Plan and reverts to previous plan when turned OFF.",
  targetPlan: "Target Power Plan:",
  autoPlan: "Auto: High Performance Preset",
  targetsTitle: "Apps to Freeze During Focus ({n})",
  addHint: "Add .exe (e.g. discord.exe)",
  add: "Add",
  quickAdd: "QUICK ADD RUNNING APPS",
  frozen: "FROZEN",
  removeFromProfile: "Remove from Focus Profile",
  onLine: "Focus Mode ON: {apps} app(s) {method} • +{mb} MB RAM freed.",
  methodSuspend: "suspended to 0% CPU",
  methodThrottled: "throttled",
  offLine: "Focus Mode OFF: Restored {n} app(s) and original Power Plan.",
  protectedGuard:
      "Safety Guardrail: \"{app}\" is protected and cannot be added.",
);
