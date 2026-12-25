import 'blocker_strings.dart';

/// Arabic for the App Blocker.
const BlockerStrings arabicBlockerStrings = BlockerStrings(
  engineTitle: "محرّك التجميد والقائمة السوداء",
  watchdogTitle: "المراقب (كل 1.5 ثانية)",
  exeHint: "مثل brave.exe أو ChatGPT.exe",
  ifeoLock: "لكل الحسابات",
  freezeApp: "جمّد التطبيق",
  frozenTitle: "البرامج المجمَّدة ({n})",
  frozenEmpty:
      "لا توجد تطبيقات مجمَّدة بعد. أضف ملف .exe في الأعلى أو اضغط تجميد في مراقب العمليات.",
  blockedCount: "حُجب {n} مرة",
  ifeoLocked: "محجوب لكل الحسابات",
  watchdogActive: "المراقب يعمل",
  toggleIfeo: "احجبه لكل الحسابات",
  unblockApp: "ألغِ حجب التطبيق",
  logsTitle: "سجل الحجب الأخير ({n})",
  logsEmpty: "لم تُسجَّل محاولات تشغيل محجوبة في هذه الجلسة.",
  logLine: "{time} · {app} — {mechanism}",
  startupTitle: "حماية بدء التشغيل والمهام",
  refreshStartup: "تحديث بدء التشغيل والمهام",
  added: "تمت إضافة \"{app}\" إلى مراقب التجميد والقائمة السوداء.",
  unblocked: "تم إلغاء حجب \"{app}\".",
  ifeoNeedsAdmin:
      "حجب تطبيق لكل الحسابات محتاج صلاحية كاملة. اسمح لـSysPulse بالتغييرات وجرّب تاني.",
  ifeoOn: "{app} بقى محجوب لكل الحسابات.",
  ifeoOff: "{app} مش محجوب لكل الحسابات خلاص.",
  watchdogOn: "بيراقب التطبيقات المحجوبة في الخلفية.",
  watchdogOff: "المراقب الخلفي متوقف.",
  enabled: "مفعَّل",
  disabled: "متوقف",
  startupToggled: '{state}: {name} ({source}).',
  startupGuardNote:
      'اقفل برامج التحديث اللي بتفضل ترجع تشتغل لوحدها.',
  startupChangeFailed: "ويندوز رفض تعديل {name}. ممكن يحتاج صلاحية كاملة.",
);
