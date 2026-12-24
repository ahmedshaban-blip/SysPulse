import 'optimizer_strings.dart';

/// Arabic for the RAM Optimizer.
const OptimizerStrings arabicOptimizerStrings = OptimizerStrings(
  memTitle: "استخدام الذاكرة الفعلية",
  memSubtitle: "المتاح الاحتياطي + الحر: {gb} غيغابايت",
  cpuTitle: "إجمالي حمل المعالج",
  cpuSubtitle: "قياس لحظي لفرق النواة والمستخدم",
  purgeTitle: "تحرير مجموعات العمل في Win32",
  purgeSubtitle:
      "يستدعي EmptyWorkingSet من psapi.dll على عمليات المستخدم غير المستثناة لتحرير الصفحات الاحتياطية المتراكمة بأمان.",
  reclaimed: "تم تحرير {mb} ميغابايت ({before}% ← {after}%)",
  purgeNow: "حرّر الذاكرة الآن",
  trimming: "جارٍ تقليص مجموعات العمل...",
  autoCleanTitle: "حد التنظيف التلقائي للذاكرة",
  autoCleanNote:
      "حرّر الذاكرة تلقائيًا إذا تجاوز الاستخدام {percent}% لمدة {seconds} ثانية.",
  ramThreshold: "حد الذاكرة:",
  sustained: "لمدة:",
  spikeTitle: "التقييد التلقائي عند ارتفاع المعالج (ProBalance)",
  spikeNote:
      "يخفض أولوية المعالج تلقائيًا للتطبيقات التي تتجاوز {percent}% لمدة تزيد على {seconds} ثانية.",
  spikePercent: "ارتفاع المعالج %:",
  duration: "المدة:",
  backgroundOnly: "تطبيقات الخلفية فقط",
  ecoIdle: "EcoQoS + خامل",
  belowNormal: "أقل من العادي",
  restoreAll: "استعادة كل المقيَّدة",
  watching: "مراقبة العمليات الخلفية لرصد ارتفاع المعالج...",
  spikeGuardHint:
      "شغّل حماية ارتفاع المعالج لتقييد التطبيقات المتفلتة تلقائيًا.",
  logLine: "{time} · {app} ({cpu}% معالج) ← {mode}",
  planTitle: "مبدّل خطة الطاقة في ويندوز",
  refreshPlans: "حدّث خطط الطاقة",
  activeScheme: "الخطة النشطة: {name}",
  detecting: "جارٍ الكشف...",
  quietPreset: 'هادئ / بارد',
  balanced: "متوازن",
  highPerf: "أداء عالٍ",
  schemes: "الخطط المثبَّتة ({n})",
  active: "نشطة",
  planSwitched: "تم تبديل خطة الطاقة إلى {name}.",
  planFailed: "تعذّر تبديل خطة الطاقة في ويندوز.",
  planActive: "خطة الطاقة النشطة: {name}.",
  planUnavailable:
      "هذا الإعداد غير متاح على هذا الجهاز (قيد الاستعداد الحديث).",
);
