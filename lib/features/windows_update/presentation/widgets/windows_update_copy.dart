/// The two lines the section has to say before the user presses anything: what
/// each level really does, and what Restore brings back.
const String pauseCopyLine =
    "Pause uses Windows' own pause setting. It changes no service and no "
    'start type.';

const String disableCopyLine =
    'Disable turns off five services and stops them: wuauserv, UsoSvc, DoSvc, '
    'BITS and WaaSMedicSvc. Restore puts each one back exactly as it was '
    'found.';

/// Named, so the user knows which service Windows would not let go of.
String refusedMessage(List<String> names) =>
    'Windows refused the change for ${names.join(', ')}.';
