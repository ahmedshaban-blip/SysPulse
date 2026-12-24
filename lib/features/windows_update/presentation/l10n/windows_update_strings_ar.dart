import 'windows_update_strings.dart';

/// Arabic that reads like an Arabic Windows utility: the pause is a pause, and
/// the five services are named as Windows names them.
const WindowsUpdateStrings arabicWindowsUpdateStrings = WindowsUpdateStrings(
  title: 'تحديثات ويندوز',
  pause: 'إيقاف مؤقت',
  disable: 'تعطيل',
  restore: 'استعادة',
  oneWeek: 'أسبوع واحد',
  weeks: '{n} أسابيع',
  pauseCopy: 'الإيقاف المؤقت يستخدم إعداد الإيقاف في ويندوز نفسه، ولا يغيّر أي '
      'خدمة ولا نوع تشغيل.',
  disableCopy: 'التعطيل يوقف خمس خدمات ويوقف تشغيلها: wuauserv وUsoSvc وDoSvc '
      'وBITS وWaaSMedicSvc. والاستعادة تعيد كل خدمة كما كانت بالضبط.',
  activeLine: 'تحديثات ويندوز تعمل الآن.',
  pausedLine: 'تحديثات ويندوز موقوفة مؤقتًا حتى {date}.',
  partialLine:
      'تم تعطيل {changed} من {total} خدمات فقط. ما زالت تعمل: {names}.',
  disabledLine: 'خدمات تحديثات ويندوز معطَّلة منذ {date}.',
  protectedNotice: 'قد يعيد Windows تشغيل DoSvc وWaaSMedicSvc من نفسه. '
      'يحفظ SysPulse نسخة من مفاتيحهما، فالاستعادة لا تعتمد عليه.',
  keyBackupNote: 'حُفظ مفتاح الخدمة في {path}',
  adminNeeded: 'تحتاج تغيير تحديثات ويندوز إلى صلاحية مدير النظام.',
  pausedStatus: 'تحديثات ويندوز موقوفة مؤقتًا حتى {date}.',
  partialStatus: 'تم تعطيل {changed} من {total} خدمات. رفض ويندوز {names}.',
  disabledStatus: 'خدمات تحديثات ويندوز معطَّلة.',
  restoredStatus: 'تمت استعادة كل شيء: الخدمات عادت كما كانت.',
  nothingToRestore: 'لا يوجد ما يمكن استعادته.',
  refused: 'رفض ويندوز التغيير في {names}.',
);
