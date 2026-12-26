import 'solo_mode_strings.dart';

/// Arabic that reads like an Arabic Windows utility: imperative, short, and
/// with the number where the Arabic sentence wants it.
const SoloModeStrings arabicSoloModeStrings = SoloModeStrings(
  title: 'الوضع الفردي',
  subtitle: 'أبقِ التطبيقات التي تحتاجها تعمل، وأزح كل ما عداها جانبًا.',
  start: 'ابدأ',
  refresh: 'تحديث',
  startFailed: 'مش قادر أقرا التطبيقات الشغالة. اضغط تحديث وجرب تاني.',
  nothingToFreeze:
      'مفيش تطبيقات تانية بنوافذ تتجمّد. اختار تطبيق تاني تحتفظ بيه، أو اقفل اللي عايز تقفله.',
  planLine: 'لما تبدأ، {n} تطبيق هيتأثر و{kept} هيفضلوا زي ما هما.',
  searchHint: 'ابحث عن تطبيق',
  noMatches: 'مفيش تطبيق بالاسم ده',
  activePillTitle: 'وضع Solo',
  activePillCounts: '{frozen} مجمّد · {closed} مغلق',
  stopSolo: 'إيقاف Solo',
  restoreFrozen: 'استعادة {n} مجمَّدة',
  countsLine: '{kept} محتفظ بها · {frozen} مجمَّدة · {closed} مغلقة',
  closeDialogTitle: 'إغلاق هذه التطبيقات؟',
  closeDialogBody: 'سيتم إغلاق {apps} تطبيقات و{processes} عمليات. '
      'إغلاق تطبيق لا يمكن التراجع عنه.',
  closeDialogCancel: 'إلغاء',
  closeDialogConfirm: 'أغلقها',
  nothingWouldClose: 'لن يُغلق أي شيء. أكِّد للمتابعة.',
  confirmLine: 'تأكيد: سيتم إغلاق {apps} تطبيقات ({processes} عمليات).',
  closedLine: 'تم إغلاق {n} تطبيقات. إغلاق تطبيق لا يمكن التراجع عنه.',
  frozenLine:
      'الوضع الفردي مفعَّل: {frozen} تطبيقات مجمَّدة، و{kept} محتفظ بها.',
  restoredLine: 'تمت استعادة {n} تطبيقات كان الوضع الفردي قد جمّدها.',
  refusedSuffix: 'رُفض أو فشل: {names}.',
  freezeNote:
      'كل ما لم تختره يُجمَّد: تبقى نوافذه وذاكرته كما هي، وزر واحد يعيد كل شيء.',
  closeNote:
      'كل ما لم تختره يُغلق. إغلاق تطبيق لا يمكن التراجع عنه، لذلك تُعرض القائمة أولًا.',
  protectedNote: 'محمي: لا يُجمَّد ولا يُغلق أبدًا',
  protectedReason: '{name} منتج أمان. الوضع الفردي لا يمسّه أبدًا.',
  selfReason: 'SysPulse لا يجمّد نفسه ولا يغلقه أبدًا.',
  systemReason: '{name} عملية نظام في ويندوز. الوضع الفردي لا يمسّها أبدًا.',
);
