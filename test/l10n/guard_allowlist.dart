/// The few literals the guard lets through, each with the reason it is not
/// something a user reads as a sentence.
///
/// Nothing here is an excuse for English copy: a value belongs on this list
/// only when translating it would be wrong, not when translating it is work.
const Set<String> allowedLiterals = <String>{
  // Units and symbols that are the same in both languages.
  '%', 'ms', 'MB', 'GB', 'KB', 'TB', '°C', '°F', 'MHz', 'GHz', 'MHz ', 'x',
  '·', '—', '–', '-', '/', ':', ' ', '',
  // Brand names: the same in both languages.
  'SysPulse', 'QUVLOX TELEMETRY', 'QUVLOX',
  // Keys, ids and formats: stored, never shown.
  'yyyy-MM-dd', 'HH:mm', '0', '1',
  // Asset file names: never shown.
  'syspulse_quvlox.ico', 'app_icon.ico', 'syspulse_quvlox_tray.ico',
  // File extensions and suffixes: not words.
  '.exe', 'exe', '.dll', '.json', '.png', '.ttf',
};

/// Native literals that are not UI copy: brand, registry paths, window class
/// names, command-line switches.
const Set<String> allowedNativeLiterals = <String>{
  'SysPulse',
  'SYSPULSE_',
  'software\\syspulse',
  'Software\\SysPulse',
  'SYSPULSE_OVERLAY',
  // Units that follow a number.
  ' MB', ' GB', 'MB', 'GB',
  // Direction arrows: symbols, the same in both languages. Written as escapes
  // so the native sources stay plain ASCII for the Windows compiler.
  r'\u2193 ',
  r'\u2191 ',
  // Font families, not copy.
  'Segoe UI',
  'Segoe UI Symbol',
  'Segoe UI Semibold',
};
