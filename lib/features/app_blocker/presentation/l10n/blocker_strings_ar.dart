import 'blocker_strings.dart';

/// Arabic for the App Blocker.
const BlockerStrings arabicBlockerStrings = BlockerStrings(
  engineTitle: "محرّك التجميد والقائمة السوداء",
  watchdogTitle: "المراقب (كل 1.5 ثانية)",
  exeHint: "مثل brave.exe أو ChatGPT.exe",
  ifeoLock: "قفل IFEO",
  freezeApp: "جمّد التطبيق",
  frozenTitle: "البرامج المجمَّدة ({n})",
  frozenEmpty:
      "لا توجد تطبيقات مجمَّدة بعد. أضف ملف .exe في الأعلى أو اضغط تجميد في مراقب العمليات.",
  blockedCount: "حُجب {n} مرة",
  ifeoLocked: "قفل IFEO في النواة",
  watchdogActive: "المراقب يعمل",
  toggleIfeo: "تبديل قفل IFEO في HKLM (مدير النظام)",
  unblockApp: "ألغِ حجب التطبيق",
  logsTitle: "سجل الحجب الأخير ({n})",
  logsEmpty: "لم تُسجَّل محاولات تشغيل محجوبة في هذه الجلسة.",
  logLine: "{time} · {app} — {mechanism}",
  startupTitle: "حماية بدء التشغيل والمهام",
  refreshStartup: "تحديث بدء التشغيل والمهام",
  added: "تمت إضافة \"{app}\" إلى مراقب التجميد والقائمة السوداء.",
  unblocked: "تم إلغاء حجب \"{app}\".",
  ifeoNeedsAdmin:
      "قفل IFEO في التسجيل يحتاج صلاحية مدير النظام. ارفع صلاحية SysPulse لقفل HKLM Image File Execution Options.",
  ifeoOn: "تم تشغيل قفل IFEO لـ{app}.",
  ifeoOff: "تمت إزالة قفل IFEO عن {app}.",
  watchdogOn: "المراقب الخلفي يعمل (كل 1.5 ثانية).",
  watchdogOff: "المراقب الخلفي متوقف.",
  enabled: "مفعَّل",
  disabled: "متوقف",
  startupToggled: '{state}: {name} ({source}).',
  startupGuardNote:
      'أوقف برامج التحديث الخلفية العالقة في HKCU/HKLM Run وفي مهام ويندوز المجدولة.',
  startupChangeFailed: "تعذّر تعديل {name}. قد تحتاج إلى صلاحية مدير النظام.",
);
