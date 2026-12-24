import 'focus_strings.dart';

/// Arabic for Focus Mode.
const FocusStrings arabicFocusStrings = FocusStrings(
  activeTitle: "وضع التركيز والألعاب مفعَّل",
  standbyTitle: "وضع التركيز والألعاب في الانتظار",
  activeSubtitle:
      "{n} تطبيقًا مجمَّد • اضغط إيقاف لاستعادة كل التطبيقات وخطة الطاقة.",
  standbySubtitle:
      "نقرة واحدة تجمّد التطبيقات الثقيلة وتحرّر الذاكرة وتغيّر خطة الطاقة في ويندوز.",
  applying: "جارٍ التطبيق...",
  deactivate: "إيقاف واستعادة",
  activate: "تفعيل وضع التركيز",
  pipelineTitle: "تحكّم خط الأتمتة",
  freezeMethodTitle: "طريقة التجميد: تعليق حقيقي (0.0% من المعالج)",
  freezeMethodSuspend:
      "يستخدم NtSuspendProcess (يجمّد التطبيقات عند 0% من المعالج، ويستعيد التبويبات كما كانت عند الخروج).",
  freezeMethodEco:
      "يستخدم وضع الكفاءة EcoQoS في ويندوز 11 (يُبقي التطبيقات تعمل بأدنى أولوية).",
  purgeTitle: "تحرير الذاكرة الاحتياطية عند التفعيل",
  purgeSubtitle: "يشغّل EmptyWorkingSet من psapi.dll فور بدء وضع التركيز.",
  planTitle: "تغيير خطة الطاقة واستعادتها تلقائيًا",
  planSubtitle: "يفعّل خطة الطاقة المختارة ويعيد الخطة السابقة عند الإيقاف.",
  targetPlan: "خطة الطاقة المستهدفة:",
  autoPlan: "تلقائي: إعداد الأداء العالي",
  targetsTitle: "تطبيقات تُجمَّد أثناء التركيز ({n})",
  addHint: "أضف ملف .exe (مثل discord.exe)",
  add: "إضافة",
  quickAdd: "إضافة سريعة للتطبيقات العاملة",
  frozen: "مجمَّد",
  removeFromProfile: "إزالة من ملف التركيز",
  onLine:
      "وضع التركيز مفعَّل: {apps} تطبيقًا {method} • تحرير {mb} م.ب من الذاكرة.",
  methodSuspend: "معلَّق عند 0% من المعالج",
  methodThrottled: "مقيَّد الأداء",
  offLine: "وضع التركيز متوقف: تمت استعادة {n} تطبيقًا وخطة الطاقة الأصلية.",
  protectedGuard: "حماية النظام: \"{app}\" محمي ولا يمكن إضافته.",
);
