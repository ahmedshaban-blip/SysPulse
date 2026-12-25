import 'service_strings.dart';

/// Arabic for the Services Manager: Windows words where Windows has words
/// (مدير النظام، نوع بدء التشغيل)، and no transliteration anywhere.
const ServiceStrings arabicServiceStrings = ServiceStrings(
  breadcrumb: 'كتالوج النظام · الخدمات',
  title: 'إدارة الخدمات',
  elevatedHint: 'يعمل SysPulse بصلاحية مرتفعة.',
  standardHint: 'يمنع ويندوز تغيير الخدمات بدون رفع الصلاحية.',
  adminElevated: 'مدير النظام',
  standardUser: 'مستخدم عادي',
  elevateUac: 'رفع الصلاحية (UAC)',
  loading: 'جارٍ التحميل…',
  refresh: 'تحديث',
  elevatedBanner: 'الصلاحية مرفوعة: التشغيل والإيقاف وإعادة التشغيل ونوع بدء '
      'التشغيل متاحة. الخدمات المحمية تبقى مقفلة حتى تشغيل الوضع المتقدم.',
  standardBanner: 'مستخدم عادي: سيرفض ويندوز معظم تغييرات الخدمات. ارفع صلاحية '
      'SysPulse للتحكم في الخدمات.',
  elevateNow: 'ارفع الصلاحية الآن',
  advancedOn: 'الوضع المتقدم: مفعّل',
  advancedOff: 'الوضع المتقدم: متوقف',
  searchHint: 'ابحث عن خدمة أو اسمها الظاهر أو حساب الدخول',
  shortcutHint: 'Ctrl K',
  filterAll: 'الكل',
  filterRunning: 'قيد التشغيل',
  filterAutomatic: 'تلقائي',
  filterThirdParty: 'طرف ثالث',
  columnService: 'الخدمة',
  columnStatus: 'الحالة',
  columnStartup: 'بدء التشغيل',
  columnLogon: 'تسجيل الدخول باسم',
  columnPid: 'رقم العملية',
  columnActions: 'إجراءات',
  sectionServices: 'الخدمات',
  sectionProtected: 'محمية من ويندوز',
  start: 'تشغيل',
  stop: 'إيقاف',
  restart: 'إعادة تشغيل',
  changeStartup: 'تغيير نوع بدء التشغيل لـ',
  moreActions: 'إجراءات أخرى',
  copyName: 'نسخ اسم الخدمة',
  locked: 'مقفلة',
  cannotControl: 'لا يستطيع SysPulse التحكم في هذه الخدمة.',
  started: 'تم تشغيل "{name}".',
  stopped: 'تم إيقاف "{name}".',
  restarted: 'تمت إعادة تشغيل "{name}".',
  startupSet: 'تم ضبط "{name}" على {startup}.',
  failureAccessDenied:
      'رفض ويندوز التغيير. ارفع صلاحية SysPulse عبر UAC ثم أعد المحاولة.',
  failureDisabled: '"{name}" معطَّلة. اضبط نوع بدء التشغيل على يدوي أو تلقائي '
      'أولًا.',
  failureDependencies: 'خدمات أخرى تعتمد على "{name}". أوقفها أولًا.',
  failureNotActive: '"{name}" متوقفة بالفعل.',
  failureAlreadyRunning: '"{name}" قيد التشغيل بالفعل.',
  failureNotFound: 'لم يعثر ويندوز على "{name}".',
  failureNoControl: 'لا يستطيع SysPulse التحكم في "{name}".',
  failureProtectedByApp: 'الخدمة "{name}" رفضت الطلب (الرمز {code}). برامج زي برامج '
      'الحماية ومساعدات الدرايفر بتحمي خدماتها: اقفل الحماية دي من جوه البرنامج '
      'نفسه، أو سيب الخدمة في حالها.',
  disabledUntilStop: 'يسري بعد توقفها',
  failureRefused: 'رفض ويندوز التغيير (الرمز {code}).',
  refusalDriver:
      '"{name}" برنامج تشغيل. برامج التشغيل للقراءة فقط في SysPulse.',
  refusalProtected: '"{name}" محمية من ويندوز. شغّل الوضع المتقدم لتغييرها.',
  elevationCancelled: 'أُلغي طلب رفع الصلاحية، فتبقى تغييرات الخدمات مقفلة.',
  readFailed: 'تعذّرت قراءة قائمة الخدمات. {error}',
  advancedTitle: 'تشغيل الوضع المتقدم؟',
  advancedUnlocks: 'الوضع المتقدم يفتح الإيقاف وإعادة التشغيل وتغيير نوع بدء '
      'التشغيل للخدمات التي يعدّها ويندوز محمية: وسيط RPC، وحزمة Defender، '
      'وسلسلة خدمة النظام.',
  advancedWarning: 'إيقاف إحداها قد يجمّد سطح المكتب أو يقطع الشبكة أو يفرض '
      'إعادة تشغيل. وما زال SysPulse يطلب تأكيدًا عند كل إجراء محمي، وإيقاف '
      'الوضع المتقدم يقفلها مرة أخرى.',
  cancel: 'إلغاء',
  turnOnAdvanced: 'تشغيل الوضع المتقدم',
  protectedTitle: '{action} {name}؟',
  protectedCritical: 'ويندوز يعدّ هذه الخدمة حرجة.',
  protectedDetails: 'الخدمة: {name} · {logon} · {startup}',
  protectedWarning: 'هذا يغيّر طريقة عمل ويندوز نفسه. إذا توقف سطح المكتب أو '
      'الشبكة عن الاستجابة، أعد التشغيل لاستعادة الحالة الافتراضية.',
  summary:
      '{total} خدمة · {running} قيد التشغيل · {automatic} تلقائية · {protected} محمية',
  changeStartupType: 'تغيير نوع بدء التشغيل',
  elevationNeeded: 'تحتاج رفع الصلاحية',
  emptyNoServices:
      'لا توجد خدمات معروضة. حدِّث القائمة أو تأكد من وصول SysPulse إلى مدير التحكم في الخدمات.',
  emptyFilter: 'لا توجد خدمة تطابق هذا البحث أو هذا التصفية.',
  anyway: '{action} على أي حال',
);
