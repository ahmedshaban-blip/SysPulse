import 'solo_mode_strings.dart';

const SoloModeStrings englishSoloModeStrings = SoloModeStrings(
  title: 'Solo Mode',
  subtitle: 'Keep the apps you need running and put everything else out of the '
      'way.',
  start: 'Start',
  refresh: 'Refresh',
  startFailed: 'Could not read the running apps. Press Refresh and try again.',
  nothingToFreeze:
      'No other apps with windows to freeze. Pick a different app to keep, or'
      ' close the ones you want gone.',
  planLine: 'Start will affect {n} apps, leaving {kept} untouched.',
  searchHint: 'Search apps',
  noMatches: 'No app matches that',
  activePillTitle: 'Solo Mode',
  activePillCounts: '{frozen} frozen · {closed} closed',
  stopSolo: 'Stop Solo',
  restoreFrozen: 'Restore {n} frozen',
  countsLine: '{kept} kept · {frozen} frozen · {closed} closed',
  closeDialogTitle: 'Close these apps?',
  closeDialogBody: '{apps} apps, {processes} processes will be closed. '
      'Closing an app cannot be undone.',
  closeDialogCancel: 'Cancel',
  closeDialogConfirm: 'Close them',
  nothingWouldClose: 'Nothing would close. Confirm to continue.',
  confirmLine: 'Confirm: {apps} apps ({processes} processes) will close.',
  closedLine: 'Closed {n} apps. Closing an app cannot be undone.',
  frozenLine: 'Solo Mode is on: {frozen} apps frozen, {kept} kept.',
  restoredLine: 'Restored {n} apps that Solo Mode had frozen.',
  refusedSuffix: 'Refused or failed: {names}.',
  freezeNote:
      'Everything you did not pick is frozen: it keeps its windows and its memory, and one control puts it all back.',
  closeNote:
      'Everything you did not pick is closed. Closing an app cannot be undone, so the list is shown first.',
  protectedNote: 'Protected: never frozen or closed',
  protectedReason: '{name} is a security product. Solo Mode never touches it.',
  selfReason: 'SysPulse never freezes or closes itself.',
  systemReason: '{name} is a Windows system process. Solo Mode never touches '
      'it.',
);
