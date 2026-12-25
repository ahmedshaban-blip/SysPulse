import 'service_strings.dart';

const ServiceStrings englishServiceStrings = ServiceStrings(
  breadcrumb: 'SYSTEM CATALOG · SERVICES',
  title: 'Services Manager',
  elevatedHint: 'SysPulse can change services right now.',
  standardHint: 'Windows will refuse most service changes until SysPulse is allowed to make them.',
  adminElevated: 'FULL ACCESS',
  standardUser: 'LIMITED ACCESS',
  elevateUac: 'Allow changes',
  loading: 'Loading…',
  refresh: 'Refresh',
  elevatedBanner: 'SysPulse can change services. '
      'Protected Windows services stay locked until Advanced mode is on.',
  standardBanner: 'Windows will refuse most service changes. Allow SysPulse to '
      'make them to control services here.',
  elevateNow: 'Allow changes',
  advancedOn: 'Advanced mode: on',
  advancedOff: 'Advanced mode: off',
  searchHint: 'Search service, display name or logon',
  shortcutHint: 'Ctrl K',
  filterAll: 'All',
  filterRunning: 'Running',
  filterAutomatic: 'Automatic',
  filterThirdParty: 'Third-party',
  columnService: 'SERVICE',
  columnStatus: 'STATUS',
  columnStartup: 'STARTUP',
  columnLogon: 'LOGON AS',
  columnPid: 'PID',
  columnActions: 'ACTIONS',
  sectionServices: 'SERVICES',
  sectionProtected: 'PROTECTED BY WINDOWS',
  start: 'Start',
  stop: 'Stop',
  restart: 'Restart',
  changeStartup: 'Change startup type for',
  moreActions: 'More actions',
  copyName: 'Copy service name',
  locked: 'Locked',
  cannotControl: 'SysPulse cannot control this service.',
  started: 'Started "{name}".',
  stopped: 'Stopped "{name}".',
  restarted: 'Restarted "{name}".',
  startupSet: 'Set "{name}" to {startup}.',
  failureAccessDenied:
      'Windows denied the change. Elevate SysPulse with UAC and try again.',
  failureDisabled:
      '"{name}" is disabled. Set its startup type to Manual or Automatic first.',
  failureDependencies: 'Other services depend on "{name}". Stop those first.',
  failureNotActive: '"{name}" is already stopped.',
  failureAlreadyRunning: '"{name}" is already running.',
  failureNotFound: 'Windows could not find "{name}".',
  failureNoControl: 'SysPulse cannot control "{name}".',
  failureProtectedByApp: '"{name}" refused the request (code {code}). Programs such as '
      'security suites and driver helpers protect their own services: turn that '
      'protection off inside that program, or leave the service alone.',
  disabledUntilStop: 'applies after it stops',
  failureRefused: 'Windows refused the change (code {code}).',
  refusalDriver: '"{name}" is a driver. Drivers stay read-only in SysPulse.',
  refusalProtected: '"{name}" is protected by Windows. '
      'Turn on Advanced mode to change it.',
  elevationCancelled:
      'UAC elevation was cancelled, so service changes stay locked.',
  readFailed: 'Could not read the service list. {error}',
  advancedTitle: 'Turn on Advanced mode?',
  advancedUnlocks: 'Advanced mode unlocks stop, restart and startup-type '
      'changes for the services Windows marks as protected: the RPC broker, '
      'the Defender stack, the servicing chain.',
  advancedWarning: 'Stopping one of them can freeze the desktop, drop the '
      'network, or force a reboot. SysPulse still asks for confirmation on '
      'every protected action, and turning Advanced mode off locks them again.',
  cancel: 'Cancel',
  turnOnAdvanced: 'Turn on Advanced mode',
  protectedTitle: '{action} {name}?',
  protectedCritical: 'Windows marks this service as critical.',
  protectedDetails: 'Service: {name} · {logon} · {startup}',
  protectedWarning: 'This changes how Windows itself runs. If the desktop or '
      'the network stops responding, reboot to restore the default state.',
  summary:
      '{total} services · {running} running · {automatic} automatic · {protected} protected',
  changeStartupType: 'Change startup type',
  elevationNeeded: 'Elevation needed',
  emptyNoServices:
      'No services reported. Refresh, or check that SysPulse can reach the service control manager.',
  emptyFilter: 'No service matches this search or filter.',
  anyway: '{action} anyway',
);
