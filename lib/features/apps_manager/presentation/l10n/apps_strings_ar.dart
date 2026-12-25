import 'apps_strings.dart';

/// Arabic for the Apps Manager: Windows words where Windows has words, and no
/// transliteration anywhere.
const AppsStrings arabicAppsStrings = AppsStrings(
  breadcrumb: "كتالوج النظام · التطبيقات",
  title: "إدارة التطبيقات",
  summary:
      "{entries} عنصرًا · {size} على القرص · {system} مكوّنات نظام · {protected} محمية",
  elevatedHint: "SysPulse قادر على إزالة التطبيقات دلوقتي.",
  standardHint: "إزالة تطبيقات بتستخدمها حسابات تانية محتاجة صلاحية كاملة.",
  adminElevated: "صلاحية كاملة",
  standardUser: "صلاحية محدودة",
  elevateUac: "اسمح بالتغييرات",
  rescan: "إعادة الفحص",
  scanning: "جارٍ الفحص…",
  searchHint: "ابحث عن تطبيق أو ناشر أو مسار تثبيت",
  shortcutHint: "Ctrl K",
  filterAll: "الكل",
  filterApplications: "التطبيقات",
  filterSystem: "النظام",
  filterStore: "المتجر",
  columnApplication: "التطبيق",
  columnType: "النوع",
  columnSize: "الحجم",
  columnInstalled: "تاريخ التثبيت",
  columnLocation: "الموقع",
  columnActions: "إجراءات",
  emptyNoApps:
      "لا توجد نتائج. أعد الفحص أو تأكد من قدرة SysPulse على قراءة مفاتيح إلغاء التثبيت.",
  emptyFilter: "لا يوجد تطبيق يطابق هذا البحث أو هذا التصفية.",
  badgeCritical: "حرج",
  badgeSystem: "نظام",
  badgeStore: "متجر",
  badgeApp: "تطبيق",
  groupGatedSuffix: "· معدودة من ويندوز، والإزالة مقيَّدة",
  sectionApplications: "التطبيقات",
  sectionSystem: "مكوّنات النظام",
  unknownPublisher: "ناشر غير معروف",
  notReported: "غير مُبلَّغ عنه",
  protectedTooltip: "لن يزيل SysPulse هذا.",
  protectedBadge: "محمي",
  uninstall: "إلغاء التثبيت",
  remove: "إزالة",
  installFolder: 'مجلد التثبيت',
  uninstallEntry: 'سجل إلغاء التثبيت',
  readFailed: "تعذّرت قراءة التطبيقات المثبَّتة. {error}",
  elevationCancelled: "أُلغي طلب رفع الصلاحية، فتبقى تغييرات النظام مقفلة.",
  removingTitle: "SysPulse: إزالة {app}",
  removed: "تمت إزالة \"{app}\".",
  removedNeedsRestart:
      "تمت إزالة \"{app}\". يطلب ويندوز إعادة التشغيل لإكمال ذلك.",
  uninstallerCancelled:
      "أُلغي برنامج إلغاء التثبيت، فما زال \"{app}\" مثبَّتًا.",
  alreadyGone: "\"{app}\" لم يكن موجودًا. تم تنظيف السجل.",
  accessDenied:
      "رفض ويندوز الإزالة. ارفع صلاحية SysPulse عبر UAC ثم أعد المحاولة.",
  uninstallerMissing: "لم يُعثر على برنامج إلغاء التثبيت الخاص بـ\"{app}\".",
  cannotRemove: "لا يستطيع SysPulse إزالة \"{app}\".",
  uninstallerFailed: "فشل برنامج إلغاء التثبيت (الرمز {code}).",
  restoreDaily:
      "لم ينشئ ويندوز نقطة استعادة جديدة، فلم تُزل أي بيانات. يسمح ويندوز بنقطة استعادة واحدة يوميًا؛ أعد المحاولة بعد تلك المدة أو راجع حماية النظام في ويندوز.",
  restoreOff:
      "حماية النظام متوقفة، فلم يمكن إنشاء نقطة استعادة. لم تُزل أي بيانات. شغّل حماية النظام في ويندوز ثم أعد المحاولة.",
  restoreUnconfirmed:
      "لم يستطع SysPulse التأكد من وجود نقطة استعادة، فلم تُزل أي بيانات. راجع حماية النظام في ويندوز ثم أعد المحاولة.",
  restoreNeedsAdmin:
      "إنشاء نقطة استعادة يحتاج صلاحية مدير النظام. ارفع صلاحية SysPulse ثم أعد المحاولة.",
  restoreUnavailable:
      "نقاط الاستعادة غير متاحة على هذا الجهاز، فلم تُزل أي بيانات.",
  protectedApp: "\"{app}\" محمي. {reason}",
  leftoversNothingDeleted: "لم يُحذف شيء. راجع المسارات ثم أعد المحاولة.",
  leftoversDeleted: "تم حذف {count} من الملفات المتبقية.",
  nothingLeftBehind: "لا شيء متبقٍ من \"{app}\".",
  leftoverTitle: "ما تبقى من {app}",
  leftoverNotice:
      "لا يُحذف شيء هنا تلقائيًا. أزل علامة أي عنصر تريد الاحتفاظ به.",
  keepEverything: "احتفظ بالكل",
  deleteSelected: "احذف {n} المحددة",
  nothingLeftBehindPage: "لا شيء متبقٍ من {app}.",
  removeTitle: "إزالة {app}؟",
  whatCanBreak: "ما الذي قد ينكسر",
  whatCanBreakLower: "ما الذي قد ينكسر",
  shipsWithWindows:
      "هذه الحزمة تأتي مع ويندوز. إزالتها قد تسحب معها ميزة من الواجهة أو المتجر.",
  otherPrograms:
      "قد تتوقف برامج أخرى عن العمل إذا كانت تعتمد على هذا المكوّن. وويندوز لا يعيده من تلقاء نفسه.",
  publisherLabel: "الناشر",
  unknown: "غير معروف",
  versionLabel: "الإصدار",
  sizeLabel: "الحجم",
  restorePointNote:
      "تُنشأ نقطة استعادة ويُتأكد من وجودها قبل إزالة أي شيء. وإذا لم ينشئها ويندوز، فلن يحدث شيء.",
  reviewLeftovers: "راجع الملفات ومفاتيح التسجيل المتبقية بعد ذلك",
  understandCheckbox: "أتفهم أن هذا المكوّن يخص ويندوز وأن إزالته قد تعطّله.",
  typeToConfirm: "اكتب الاسم للتأكيد: {app}",
  typeToConfirmHint: "اكتب الاسم للتأكيد",
  cancel: "إلغاء",
  removePermanently: "إزالة نهائيًا",
  uninstallTitle: "إلغاء تثبيت {app}؟",
  removalLabel: "طريقة الإزالة",
  storePackage: "حزمة متجر (Remove-AppxPackage)",
  msiPackage: "MSI · {code}",
  vendorUninstaller: "برنامج إلغاء التثبيت من الناشر",
  storeRemovalNote:
      "تُزال الحزمة من هذا الجهاز. ملفاتك في حساب التطبيق تبقى كما هي، ويمكن للمتجر تثبيتها مرة أخرى.",
  vendorRemovalNote:
      "يشغّل هذا برنامج إلغاء التثبيت من الناشر. ويمكن مراجعة أي شيء يتركه بعد ذلك.",
  scopeThisAccount: "حساب ويندوز هذا فقط",
  scopeThisAccountDetail: "لا يحتاج رفع صلاحية.",
  scopeAllUsers: "كل مستخدمي هذا الجهاز",
  scopeAllUsersDetail:
      "يحتاج صلاحية مدير النظام. وسيفقد الآخرون التطبيق أيضًا.",
  quietRun: "شغّله بصمت حيث يسمح المثبّت",
);
