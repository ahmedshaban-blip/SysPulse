import 'windows_update_strings.dart';

const WindowsUpdateStrings englishWindowsUpdateStrings = WindowsUpdateStrings(
  title: 'Windows Update',
  pause: 'Pause',
  disable: 'Disable',
  restore: 'Restore',
  oneWeek: '1 week',
  weeks: '{n} weeks',
  pauseCopy: "Pause uses Windows' own pause setting. It changes no service and "
      'no start type.',
  disableCopy: 'Disable turns off five services and stops them: wuauserv, '
      'UsoSvc, DoSvc, BITS and WaaSMedicSvc. Restore puts each one back '
      'exactly as it was found.',
  activeLine: 'Windows Update is active.',
  pausedLine: 'Windows Update is paused until {date}.',
  partialLine:
      'Only {changed} of {total} services are disabled. Still enabled: {names}.',
  disabledLine: 'Windows Update services are disabled since {date}.',
  protectedNotice: 'Windows may turn DoSvc and WaaSMedicSvc back on by itself. '
      'SysPulse keeps a copy of their keys, so recovery never depends on it.',
  keyBackupNote: 'Service key saved to {path}',
  adminNeeded: 'Administrator permission is required to change Windows Update.',
  pausedStatus: 'Windows Update is paused until {date}.',
  partialStatus:
      'Disabled {changed} of {total} services. Windows refused {names}.',
  disabledStatus: 'Windows Update services are disabled.',
  restoredStatus: 'Everything restored: services are back as they were.',
  nothingToRestore: 'There is nothing to restore.',
  refused: 'Windows refused the change for {names}.',
);
